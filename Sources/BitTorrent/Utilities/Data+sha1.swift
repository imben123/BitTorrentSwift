//
//  Data+sha1.swift
//  BitTorrent
//
//  Created by Ben Davis on 25/03/2016.
//  Copyright © 2016 Ben Davis. All rights reserved.
//

import Foundation
import CryptoKit

extension Data {
    
    func sha1() -> Data {
        return Data(Insecure.SHA1.hash(data: self))
    }
}
