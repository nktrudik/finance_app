//
//  MultipartFormDataBuilder.swift
//  Finly
//
//  Created by Кирилл on 04.01.2026.
//

import Foundation

enum MultipartFormDataBuilder {

    static func build(
        fileURL: URL,
        fieldName: String,
        boundary: String
    ) throws -> Data {

        var data = Data()
        let filename = fileURL.lastPathComponent
        let fileData = try Data(contentsOf: fileURL)

        data.append("--\(boundary)\r\n")
        data.append("Content-Disposition: form-data; name=\"\(fieldName)\"; filename=\"\(filename)\"\r\n")
        data.append("Content-Type: text/csv\r\n\r\n")
        data.append(fileData)
        data.append("\r\n")
        data.append("--\(boundary)--\r\n")

        return data
    }
}

private extension Data {
    mutating func append(_ string: String) {
        append(string.data(using: .utf8)!)
    }
}
