//
//  TorrentFileInfo.swift
//  BitTorrent
//
//  Created by Ben Davis on 23/07/2017.
//  Copyright © 2017 Ben Davis. All rights reserved.
//

import Foundation

public class TorrentFileInfo {
    public let path: String
    public let length: Int
    public let md5sum: String?
    
    init(path: String, length: Int, md5sum: String?) {
        self.path = path
        self.length = length
        self.md5sum = md5sum
    }
    
    convenience init?(dictionary: [ String : AnyObject ]) {
        
        // Some clients add "path.utf-8" alongside a legacy-encoded "path"
        let pathData = (dictionary["path.utf-8"] as? [Data]) ?? (dictionary["path"] as? [Data])
        
        guard let length = dictionary["length"] as? Int, length >= 0,
            let pathData = pathData, !pathData.isEmpty else {
                return nil
        }
        
        var pathComponents: [String] = []
        for componentData in pathData {
            guard let component = String(utf8Data: componentData),
                TorrentFileInfo.isSafePathComponent(component) else {
                    return nil
            }
            pathComponents.append(component)
        }
        
        let path = pathComponents.joined(separator: "/")
        
        let md5sumData = dictionary["md5sum"] as? Data
        let md5sum = String(asciiData: md5sumData)
        
        self.init(path: path, length: length, md5sum: md5sum)
    }
}

extension TorrentFileInfo {
    
    /// Whether a name from a torrent file can be used as a single file or folder name
    /// without escaping the download directory.
    static func isSafePathComponent(_ component: String) -> Bool {
        return !component.isEmpty
            && component != "."
            && component != ".."
            && !component.contains("/")
            && !component.contains("\0")
    }
}

extension String {
    
    /// Decodes UTF-8 text from a torrent file. ASCII is a subset of UTF-8.
    init?(utf8Data data: Data?) {
        guard let data = data else { return nil }
        self.init(data: data, encoding: .utf8)
    }
}
