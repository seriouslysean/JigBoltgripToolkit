// Every line of text in an image, with each word's box, as JSON on stdout: tools/media/names.py reads it.
//   swift tools/media/ocr.swift IMAGE
// Apple's Vision reads the text, built into macOS. Game text on a Deck capture is 8 to 10 px tall, under what Vision
// reads at size, so it reads a 3x copy. Boxes are in the image's own pixels, top-left origin: x0 y0 x1 y1.
import AppKit
import Foundation
import Vision

let path = CommandLine.arguments[1]
let scale = 3
guard let image = NSImage(contentsOfFile: path),
	let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
	let context = CGContext(
		data: nil, width: cg.width * scale, height: cg.height * scale, bitsPerComponent: 8, bytesPerRow: 0,
		space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
else {
	FileHandle.standardError.write("ocr: cannot read \(path)\n".data(using: .utf8)!)
	exit(1)
}
context.interpolationQuality = .high
context.draw(cg, in: CGRect(x: 0, y: 0, width: cg.width * scale, height: cg.height * scale))
let request = VNRecognizeTextRequest()
request.recognitionLevel = .accurate
request.usesLanguageCorrection = false
try VNImageRequestHandler(cgImage: context.makeImage()!).perform([request])

let w = Double(cg.width), h = Double(cg.height)
func box(_ b: CGRect) -> [Int] {
	[Int(b.minX * w), Int((1 - b.maxY) * h), Int((b.maxX * w).rounded(.up)), Int(((1 - b.minY) * h).rounded(.up))]
}
var lines: [[String: Any]] = []
for observation in request.results ?? [] {
	guard let candidate = observation.topCandidates(1).first else { continue }
	let text = candidate.string
	var words: [[String: Any]] = []
	text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: .byWords) { word, range, _, _ in
		if let word, let b = try? candidate.boundingBox(for: range)?.boundingBox {
			words.append(["text": word, "box": box(b)])
		}
	}
	lines.append(["text": text, "box": box(observation.boundingBox), "words": words])
}
print(String(data: try JSONSerialization.data(withJSONObject: ["width": cg.width, "height": cg.height, "lines": lines]), encoding: .utf8)!)
