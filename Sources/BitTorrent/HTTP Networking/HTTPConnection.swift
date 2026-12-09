//
//  HTTPConnection.swift
//  BitTorrent
//
//  Created by Ben Davis on 27/06/2017.
//  Copyright © 2017 Ben Davis. All rights reserved.
//

import Foundation

struct HTTPResponse {
    let completed: Bool
    let responseData: Data?
    let statusCode: Int
    
    init(completed: Bool, responseData: Data? = nil, statusCode: Int = 0) {
        self.completed = completed
        self.responseData = responseData
        self.statusCode = statusCode;
    }
    
    init(data: Data?, response: URLResponse?, error: Error?) {
        
        guard let data = data,
            let httpResponse = response as? HTTPURLResponse,
            error == nil else {
                
                self.init(completed: false)
                return
        }
        
        self.init(completed: true, responseData: data, statusCode: httpResponse.statusCode)
    }
}

protocol BasicHTTPConnection {
    func makeRequest(url: URL, urlParameters: [String: String]?, completion: @escaping (HTTPResponse)->Void)
}

class HTTPConnection: BasicHTTPConnection {
    
    private let session: URLSession
    
    init(session: URLSession = .shared) {
        self.session = session
    }
    
    func makeRequest(url: URL, urlParameters: [String: String]? = nil, completion: @escaping (HTTPResponse)->Void) {
        
        guard let requestURL = HTTPConnection.url(url, withParameters: urlParameters) else {
            completion(HTTPResponse(completed: false))
            return
        }
        
        session.dataTask(with: requestURL) { data, response, error in
            let result = HTTPResponse(data: data, response: response, error: error)
            DispatchQueue.main.async {
                completion(result)
            }
        }.resume()
    }
    
    /// Appends the parameters to the URL's query string.
    ///
    /// Values are percent-encoded, except `info_hash`, which callers pass already
    /// percent-encoded (it is raw binary) and so is appended as-is.
    static func url(_ url: URL, withParameters parameters: [String: String]?) -> URL? {
        
        guard let parameters = parameters, !parameters.isEmpty else {
            return url
        }
        
        let preEncodedKeys: Set<String> = ["info_hash"]
        
        let query = parameters
            .sorted { $0.key < $1.key }
            .map { key, value -> String in
                let encodedKey = key.urlEncodedQueryComponent
                let encodedValue = preEncodedKeys.contains(key) ? value : value.urlEncodedQueryComponent
                return encodedKey + "=" + encodedValue
            }
            .joined(separator: "&")
        
        var urlString = url.absoluteString
        urlString += (url.query == nil ? "?" : "&") + query
        return URL(string: urlString)
    }
}

private extension String {
    
    var urlEncodedQueryComponent: String {
        // RFC 3986 unreserved characters only, as Alamofire's URLEncoding did.
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return addingPercentEncoding(withAllowedCharacters: allowed) ?? self
    }
}
