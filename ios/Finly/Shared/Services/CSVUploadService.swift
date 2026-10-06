import Foundation

enum CSVUploadService {
    static func preview(fileURL: URL) throws -> CSVPreview {
        let access = fileURL.startAccessingSecurityScopedResource()
        defer { if access { fileURL.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: fileURL)
        guard data.count <= 10_000_000 else { return CSVPreview(errors: ["Файл больше 10 МБ."]) }
        guard let text = String(data: data, encoding: .utf8) else {
            return CSVPreview(errors: ["Сохрани CSV в кодировке UTF-8."])
        }
        return CSVParser.parse(text)
    }

}
