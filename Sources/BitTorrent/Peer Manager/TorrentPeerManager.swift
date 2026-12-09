//
//  TorrentPeerManager.swift
//  BitTorrent
//
//  Created by Ben Davis on 12/08/2017.
//  Copyright © 2017 Ben Davis. All rights reserved.
//

import Foundation

protocol TorrentPeerManagerDelegate: AnyObject {
    
    /// - returns: `true` if the piece was valid and stored.
    func torrentPeerManager(_ sender: TorrentPeerManager,
                            downloadedPieceAtIndex pieceIndex: Int,
                            piece: Data) -> Bool
    
    func torrentPeerManager(_ sender: TorrentPeerManager, failedToGetPieceAtIndex index: Int)
    
    func torrentPeerManagerNeedsMorePeers(_ sender: TorrentPeerManager)
    
    func torrentPeerManagerCurrentBitfieldForHandshake(_ sender: TorrentPeerManager) -> BitField
    
    func torrentPeerManager(_ sender: TorrentPeerManager,
                            nextPieceFromAvailable availablePieces: BitField) -> TorrentPieceRequest?
    
    func torrentPeerManager(_ sender: TorrentPeerManager, peerRequiresPieceAtIndex index: Int) -> Data?
}

class TorrentPeerManager {
    
    var enableLogging = false {
        didSet {
            for peer in peers {
                peer.enableLogging = enableLogging
            }
        }
    }
    
    var maximumNumberOfConnectedPeers = 20 // variable for testing
    var minimumNumberOfConnectedPeers = 5  // variable for testing
    let maximumNumberOfPiecesPerPeer = 2
    
    weak var delegate: TorrentPeerManagerDelegate?
    
    let clientId: Data
    let infoHash: Data
    let bitFieldSize: Int
    
    private(set) var peers: [TorrentPeer] = []
    var numberOfConnectedPeers: Int {
        return peers.filter({ $0.connected }).count
    }
    var numberOfConnectedSeeds: Int {
        return peers.filter({ $0.connected && $0.currentProgress.complete }).count
    }
    
    private(set) var downloadSpeedTracker: NetworkSpeedTrackable!
    private(set) var uploadSpeedTracker: NetworkSpeedTrackable!
    
    private var numberOfBytesUploadedToLostPeers = 0
    var numberOfBytesUploaded: Int {
        return numberOfBytesUploadedToLostPeers + uploadSpeedTracker.totalNumberOfBytes
    }
    
    init(clientId: Data, infoHash: Data, bitFieldSize: Int) {
        self.clientId = clientId
        self.infoHash = infoHash
        self.bitFieldSize = bitFieldSize
        self.downloadSpeedTracker = CombinedNetworkSpeedTracker { [unowned self] in
            return self.peers.map { $0.downloadSpeedTracker }
        }
        self.uploadSpeedTracker = CombinedNetworkSpeedTracker { [unowned self] in
            return self.peers.map { $0.uploadSpeedTracker }
        }
    }
    
    // Exposed for testing
    var peerFactory = TorrentPeer.init(peerInfo: infoHash: bitFieldSize:)
    
    func addPeers(withInfo peerInfos: [TorrentPeerInfo]) {
        let newPeers = peerInfos.map { (peerInfo: TorrentPeerInfo) -> TorrentPeer in
            let result = peerFactory(peerInfo, infoHash, bitFieldSize)
            result.enableLogging = self.enableLogging
            return result
        }
        peers.append(contentsOf: newPeers)
        connectToPeersIfNeeded(peers: newPeers)
    }
    
    func addPeer(_ peer: TorrentPeer) {
        peer.delegate = self
        peer.enableLogging = enableLogging
        peers.append(peer)
    }
    
    fileprivate func connectToPeersIfNeeded(peers: [TorrentPeer]) {
        
        guard let delegate = delegate else { return }
        
        let max = maximumNumberOfConnectedPeers - numberOfConnectedPeers
        let numberToConnectTo = min(max, peers.count)
        
        let bitField = delegate.torrentPeerManagerCurrentBitfieldForHandshake(self)
        let peersToConnectTo = peers[0 ..< numberToConnectTo]
        connectToPeers(peersToConnectTo, bitField: bitField)
        if numberOfConnectedPeers < minimumNumberOfConnectedPeers {
            delegate.torrentPeerManagerNeedsMorePeers(self)
        }
    }
    
    // Using sequence to allow array slices
    private func connectToPeers<T: Sequence>(_ peers: T, bitField: BitField) where T.Element == TorrentPeer {
        for peer in peers {
            peer.delegate = self
            do {
                try peer.connect(withHandshakeData: (clientId: clientId, bitField: bitField))
            } catch let error {
                print("Unable to create new TCP socket. Error: \(error)")
            }
        }
    }
}

extension TorrentPeerManager: TorrentPeerDelegate {
    
    private var disconnectedPeers: [TorrentPeer] {
        return peers.filter { !$0.connected }
    }
    
    func peerHasNewAvailablePieces(_ sender: TorrentPeer) {
        if sender.numberOfPiecesDownloading < maximumNumberOfPiecesPerPeer {
            requestNextPiece(from: sender)
        }
    }
    
    func peerLost(_ sender: TorrentPeer) {
        guard let index = peers.index(where: { $0 === sender }) else { return }
        peers.remove(at: index)
        numberOfBytesUploadedToLostPeers += sender.uploadSpeedTracker.totalNumberOfBytes
        connectToPeersIfNeeded(peers: disconnectedPeers)
        if enableLogging { print("Lost Peer: \(sender.peerInfo.ip):\(sender.peerInfo.port)")}
    }
    
    func peer(_ sender: TorrentPeer, gotPieceAtIndex index: Int, piece: Data) {
        let accepted = delegate?.torrentPeerManager(self, downloadedPieceAtIndex: index, piece: piece) ?? false
        if accepted {
            for peer in peers {
                peer.sendHave(pieceAtIndex: index)
            }
        } else if enableLogging {
            print("Discarded piece \(index) from \(sender.peerInfo.ip): hash didn't match")
        }
        requestNextPiece(from: sender)
    }
    
    func peer(_ sender: TorrentPeer, failedToGetPieceAtIndex index: Int) {
        delegate?.torrentPeerManager(self, failedToGetPieceAtIndex: index)
    }
    
    func peer(_ sender: TorrentPeer, requestedPieceAtIndex index: Int) -> Data? {
        return delegate?.torrentPeerManager(self, peerRequiresPieceAtIndex: index)
    }
    
    // MARK: -
    
    private func requestNextPiece(from peer: TorrentPeer) {
        if let pieceRequest = delegate?.torrentPeerManager(self, nextPieceFromAvailable: peer.currentProgress) {
            peer.downloadPiece(atIndex: pieceRequest.pieceIndex, size: pieceRequest.size)
        }
    }
}
