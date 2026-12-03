import ImageIO
import UIKit

enum PortraitMedia {
    nonisolated static func thumbnail(_ url: URL, maxSize: Int = 960) -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return thumbnail(source, maxSize: maxSize)
    }

    nonisolated static func prepare(_ data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return thumbnail(source, maxSize: 2400)?.jpegData(compressionQuality: 0.88)
    }

    nonisolated private static func thumbnail(_ source: CGImageSource, maxSize: Int) -> UIImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxSize
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary).map { UIImage(cgImage: $0) }
    }
}

enum ContactSheet {
    private struct Card: Sendable {
        let portrait: Portrait
        let photo: URL
        let date: String
    }

    enum ExportError: Error { case missingPhoto }

    @MainActor
    static func make(bird: Bird, archive: FlockArchive) async throws -> URL {
        let cards = try bird.timeline.map {
            try Card(portrait: $0, photo: archive.photoURL($0), date: BirdDay.label($0.day))
        }
        let name = bird.name
        return try await Task.detached(priority: .userInitiated) {
            try render(name: name, cards: cards)
        }.value
    }

    nonisolated private static func render(name: String, cards: [Card]) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("\(AppIdentity.displayName) \(String(localized: "Contact Sheet")).pdf")

        let page = CGRect(x: 0, y: 0, width: 612, height: 792)
        let width: CGFloat = 264
        let photoHeight: CGFloat = 145
        let margin: CGFloat = 30
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byCharWrapping
        let captionFont: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11), .paragraphStyle: paragraph, .foregroundColor: UIColor.black
        ]
        let titleFont: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 19), .foregroundColor: UIColor.black]
        let dateFont: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 11), .foregroundColor: UIColor.black]
        let descriptionFont: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 10), .foregroundColor: UIColor.darkGray]
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: String(localized: "\(name) · Contact sheet"),
            kCGPDFContextAuthor as String: AppIdentity.displayName
        ]
        var readingFailed = false

        try UIGraphicsPDFRenderer(bounds: page, format: format).writePDF(to: url) { context in
            var pageNumber = 0
            func beginPage() {
                pageNumber += 1
                context.beginPage()
                (name as NSString).draw(in: CGRect(x: margin, y: 24, width: 552, height: 25), withAttributes: titleFont)
                (String(localized: "\(AppIdentity.displayName) · Contact sheet · Page \(pageNumber)") as NSString).draw(at: CGPoint(x: margin, y: 50), withAttributes: descriptionFont)
            }

            beginPage()
            var y: CGFloat = 75
            for index in stride(from: 0, to: cards.count, by: 2) {
                let row = cards[index..<min(index + 2, cards.count)]
                let captionHeight = row.map { card in
                    (card.portrait.caption as NSString).boundingRect(
                        with: CGSize(width: width, height: .greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        attributes: captionFont, context: nil
                    ).height.rounded(.up)
                }.max() ?? 0
                let rowHeight = photoHeight + 23 + captionHeight + 14
                if y + rowHeight > page.maxY - margin { beginPage(); y = 75 }
                for (column, card) in row.enumerated() {
                    let x = margin + CGFloat(column) * (width + 24)
                    guard let photo = PortraitMedia.thumbnail(card.photo, maxSize: 850) else {
                        readingFailed = true
                        continue
                    }
                    let area = CGRect(x: x, y: y, width: width, height: photoHeight)
                    UIColor(white: 0.96, alpha: 1).setFill()
                    context.fill(area)
                    let scale = min(area.width / photo.size.width, area.height / photo.size.height)
                    let size = CGSize(width: photo.size.width * scale, height: photo.size.height * scale)
                    photo.draw(in: CGRect(x: area.midX - size.width / 2, y: area.midY - size.height / 2, width: size.width, height: size.height))
                    (card.date as NSString).draw(at: CGPoint(x: x, y: y + photoHeight + 5), withAttributes: dateFont)
                    (card.portrait.caption as NSString).draw(
                        with: CGRect(x: x, y: y + photoHeight + 22, width: width, height: captionHeight + 1),
                        options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: captionFont, context: nil
                    )
                }
                y += rowHeight
            }
        }
        if readingFailed {
            try? FileManager.default.removeItem(at: folder)
            throw ExportError.missingPhoto
        }
        return url
    }
}
