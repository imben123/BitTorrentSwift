//
//  TorrentProgressManagerTests.swift
//  BitTorrentTests
//
//  Created by Ben Davis on 12/08/2017.
//  Copyright © 2017 Ben Davis. All rights reserved.
//

import XCTest
@testable import BitTorrent

class TorrentProgressManagerTests: XCTestCase {
    
    var fileManager: TorrentFileManager!
    var fileHandle: FileHandleFake!
    var sut: TorrentProgressManager!
    
    let metaInfo: TorrentMetaInfo = {
        let path = Bundle.module.path(forResource: "TestText", ofType: "torrent")
        let data = try! Data(contentsOf: URL(fileURLWithPath: path!))
        return TorrentMetaInfo(data: data)!
    }()
    
    let finalData: Data = {
        let path = Bundle.module.path(forResource: "text", ofType: "txt")
        return try! Data(contentsOf: URL(fileURLWithPath: path!))
    }()
    
    let completeBitField: BitField = {
        var result = BitField(size: 1)
        result.set(at: 0)
        return result
    }()
    
    override func setUp() {
        super.setUp()
        
        let data = Data(repeating: 0, count: metaInfo.info.length)
        fileHandle = FileHandleFake(data: data)
        
        fileManager = TorrentFileManager(metaInfo: metaInfo,
                                         rootDirectory: "/",
                                         fileHandles: [fileHandle])
        
        let progress = TorrentProgress(size: metaInfo.info.pieces.count)
        
        sut = TorrentProgressManager(fileManager: fileManager, progress: progress)
    }
    
    func test_canForceReCheck() {
        
        // Given
        fileHandle.data = finalData
        
        // When
        sut.forceReCheck()
        
        // Then
        XCTAssert(sut.progress.complete)
    }
    
    func test_exampleMetaInfoOnlyHas1Piece() {
        XCTAssertEqual(metaInfo.info.pieces.count, 1)
    }
    
    func test_canGetNextPieceToDownload() {
        
        let resultOptional = sut.getNextPieceToDownload(from: completeBitField)
        guard let result = resultOptional else {
            XCTFail("Couldn't get a piece to download")
            return
        }
        
        XCTAssertEqual(result.pieceIndex, 0)
        XCTAssertEqual(result.size, metaInfo.info.lengthOfPiece(at: 0))
        XCTAssertEqual(result.checksum, metaInfo.info.pieces[0])
    }
    
    func test_currentlyDownloadingPieceIsNotReturned() {
        _ = sut.getNextPieceToDownload(from: completeBitField)
        let result = sut.getNextPieceToDownload(from: completeBitField)
        XCTAssertNil(result)
    }
    
    func test_downloadedPieceIsNotReturned() {
        _ = sut.getNextPieceToDownload(from: completeBitField)
        
        let data = finalData
        sut.setDownloadedPiece(data, pieceIndex: 0)
        
        let result = sut.getNextPieceToDownload(from: completeBitField)
        XCTAssertNil(result)
    }
    
    func test_pieceReturnedAgainIfLost() {
        _ = sut.getNextPieceToDownload(from: completeBitField)
        sut.setLostPiece(at: 0)
        let result = sut.getNextPieceToDownload(from: completeBitField)
        XCTAssertNotNil(result)
    }
    
    func test_downloadedPieceIsSavedToFile() {
        _ = sut.getNextPieceToDownload(from: completeBitField)
        
        let data = finalData
        sut.setDownloadedPiece(data, pieceIndex: 0)
        
        XCTAssertEqual(fileHandle.data, data)
    }
    
    func test_doesNotReturnUnavailablePieces() {
        let emptyBitField = BitField(size: 1)
        let result = sut.getNextPieceToDownload(from: emptyBitField)
        XCTAssertNil(result)
    }
    
    // MARK: - Piece verification
    
    func test_validPieceIsAcceptedAndSaved() {
        
        // Given
        _ = sut.getNextPieceToDownload(from: completeBitField)
        
        // When
        let accepted = sut.setDownloadedPiece(finalData, pieceIndex: 0)
        
        // Then
        XCTAssert(accepted)
        XCTAssert(sut.progress.hasPiece(0))
        XCTAssertEqual(fileHandle.data, finalData)
    }
    
    func test_corruptPieceIsRejectedAndNotSaved() {
        
        // Given
        _ = sut.getNextPieceToDownload(from: completeBitField)
        var corruptData = finalData
        corruptData[corruptData.startIndex] ^= 0xFF
        
        // When
        let accepted = sut.setDownloadedPiece(corruptData, pieceIndex: 0)
        
        // Then
        XCTAssertFalse(accepted)
        XCTAssertFalse(sut.progress.hasPiece(0))
        XCTAssertEqual(fileHandle.data, Data(repeating: 0, count: metaInfo.info.length))
    }
    
    func test_corruptPieceCanBeDownloadedAgain() {
        
        // Given
        _ = sut.getNextPieceToDownload(from: completeBitField)
        sut.setDownloadedPiece(Data([1, 2, 3]), pieceIndex: 0)
        
        // When
        let result = sut.getNextPieceToDownload(from: completeBitField)
        
        // Then
        XCTAssertEqual(result?.pieceIndex, 0)
    }
    
    func test_pieceWithInvalidIndexIsRejected() {
        XCTAssertFalse(sut.setDownloadedPiece(finalData, pieceIndex: 99))
        XCTAssertFalse(sut.setDownloadedPiece(finalData, pieceIndex: -1))
    }
    
    // MARK: - Byte counts
    
    func test_byteCountsUseActualPieceLengths() {
        
        // The test torrent's only piece is shorter than the piece length
        XCTAssertLessThan(metaInfo.info.length, metaInfo.info.pieceLength)
        XCTAssertEqual(sut.numberOfBytesDownloaded, 0)
        XCTAssertEqual(sut.numberOfBytesRemaining, metaInfo.info.length)
        
        _ = sut.getNextPieceToDownload(from: completeBitField)
        sut.setDownloadedPiece(finalData, pieceIndex: 0)
        
        XCTAssertEqual(sut.numberOfBytesDownloaded, metaInfo.info.length)
        XCTAssertEqual(sut.numberOfBytesRemaining, 0)
    }
}
