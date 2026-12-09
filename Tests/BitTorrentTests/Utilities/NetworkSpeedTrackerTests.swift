//
//  NetworkSpeedTrackerTests.swift
//  BitTorrentTests
//
//  Created by Ben Davis on 13/08/2017.
//  Copyright © 2017 Ben Davis. All rights reserved.
//

import XCTest
@testable import BitTorrent

class NetworkSpeedTrackerTests: XCTestCase {
    
    func test_increaseBytes() {
        var sut = NetworkSpeedTracker()
        sut.increase(by: 10)
        XCTAssertEqual(sut.totalNumberOfBytes, 10)
    }
    
    func test_canGetBytesDownloadedSinceDate() {
        var sut = NetworkSpeedTracker()
        sut.increase(by: 2)
        Thread.sleep(forTimeInterval: 0.002) // Ensure distinct timestamps
        let date = Date()
        Thread.sleep(forTimeInterval: 0.002)
        sut.increase(by: 10)
        sut.increase(by: 5)
        XCTAssertEqual(sut.numberOfBytesDownloaded(since: date), 15)
    }
    
    func test_0BytesIfNoDataRecrodedSince() {
        var sut = NetworkSpeedTracker()
        sut.increase(by: 2)
        let date = Date()
        XCTAssertEqual(sut.numberOfBytesDownloaded(since: date), 0)
    }
    
    func test_canGetBytesOverAllTime() {
        let date = Date()
        var sut = NetworkSpeedTracker()
        sut.increase(by: 10)
        sut.increase(by: 5)
        XCTAssertEqual(sut.numberOfBytesDownloaded(since: date), 15)
    }
    
    func test_canGetBytesDownloadedOverTimePeriod() {
        var sut = NetworkSpeedTracker()
        sut.increase(by: 2)
        usleep(2000)
        sut.increase(by: 10)
        sut.increase(by: 5)
        let timePeriod: TimeInterval = 0.002
        XCTAssertEqual(sut.numberOfBytesDownloaded(over: timePeriod), 15)
    }
    
    func test_oldDataPointsAreDiscarded() {
        var sut = NetworkSpeedTracker()
        let start = Date()
        for second in 0..<1000 {
            sut.increase(by: 1, at: start.addingTimeInterval(TimeInterval(second)))
        }
        XCTAssertLessThanOrEqual(sut.numberOfDataPoints, Int(NetworkSpeedTracker.maximumHistory) + 2)
        XCTAssertEqual(sut.totalNumberOfBytes, 1000)
    }
    
    func test_queriesWithinHistoryStayExactAfterDiscarding() {
        var sut = NetworkSpeedTracker()
        let start = Date()
        for second in 0..<1000 {
            sut.increase(by: 1, at: start.addingTimeInterval(TimeInterval(second)))
        }
        // Points at 990...999 were recorded after this date
        let since = start.addingTimeInterval(989.5)
        XCTAssertEqual(sut.numberOfBytesDownloaded(since: since), 10)
    }
}
