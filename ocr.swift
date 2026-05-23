import Vision
import AppKit
import Foundation

let stderr = FileHandle.standardError

guard CommandLine.arguments.count >= 2 else {
    let msg = "Usage: ocr <image_path> [language]\n"
    stderr.write(msg.data(using: .utf8)!)
    exit(1)
}

let imagePath = CommandLine.arguments[1]
let lang = CommandLine.arguments.count >= 3 ? CommandLine.arguments[2] : "zh-Hans"

guard FileManager.default.fileExists(atPath: imagePath) else {
    let msg = "Error: file not found: \(imagePath)\n"
    stderr.write(msg.data(using: .utf8)!)
    exit(1)
}

guard let image = NSImage(contentsOfFile: imagePath),
      let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    let msg = "Error: cannot load image: \(imagePath)\n"
    stderr.write(msg.data(using: .utf8)!)
    exit(1)
}

let semaphore = DispatchSemaphore(value: 0)
var resultText = ""

let request = VNRecognizeTextRequest { request, error in
    defer { semaphore.signal() }
    if let error = error {
        let msg = "Error: \(error.localizedDescription)\n"
        stderr.write(msg.data(using: .utf8)!)
        return
    }
    guard let observations = request.results as? [VNRecognizedTextObservation] else { return }
    let lines = observations.compactMap { $0.topCandidates(1).first?.string }
    resultText = lines.joined(separator: "\n")
}

request.recognitionLevel = VNRequestTextRecognitionLevel.accurate
request.usesLanguageCorrection = true
request.recognitionLanguages = [lang, "en", "zh-Hans", "zh-Hant"]

let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
try handler.perform([request])
semaphore.wait()

if resultText.isEmpty {
    print("(no text detected)")
} else {
    print(resultText)
}
