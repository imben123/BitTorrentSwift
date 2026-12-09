//
//  AppDelegate.swift
//  BitTorrentExample
//
//  Created by Ben Davis on 02/01/2016.
//  Copyright © 2016 Ben Davis. All rights reserved.
//

import UIKit
import BitTorrent

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    
    private(set) lazy var torrentClient: TorrentClient = {
        guard let metaInfo = TorrentMetaInfo(named: "TestText") else {
            fatalError("TestText.torrent is missing from the app bundle")
        }
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let pathRoot = documents.appendingPathComponent("Torrent Downloads").path
        print(pathRoot)
        do {
            return try TorrentClient(metaInfo: metaInfo, rootDirectory: pathRoot)
        } catch {
            fatalError("Couldn't set up the download directory: \(error)")
        }
    }()
    
    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    
    var window: UIWindow?
    
    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene,
            let appDelegate = UIApplication.shared.delegate as? AppDelegate else { return }
        
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = TorrentViewController(torrentClient: appDelegate.torrentClient)
        window.backgroundColor = .systemBackground
        window.makeKeyAndVisible()
        self.window = window
    }
}
