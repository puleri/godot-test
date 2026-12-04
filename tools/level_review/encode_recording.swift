import AVFoundation
import ImageIO

func sourceImage(_ url: URL) -> CGImage? {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    return CGImageSourceCreateImageAtIndex(source, 0, nil)
}

func writeMovie(frames: URL, output: URL) throws -> Int {
    let images = try FileManager.default.contentsOfDirectory(at: frames, includingPropertiesForKeys: nil)
        .filter { $0.pathExtension == "jpg" }
        .sorted { $0.lastPathComponent < $1.lastPathComponent }
    guard let firstURL = images.first, let first = sourceImage(firstURL) else { throw CocoaError(.fileReadCorruptFile) }
    let width = first.width & ~1
    let height = first.height & ~1
    let writer = try AVAssetWriter(outputURL: output, fileType: .mp4)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: width,
        AVVideoHeightKey: height,
        AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 1_400_000],
    ])
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
        kCVPixelBufferWidthKey as String: width,
        kCVPixelBufferHeightKey as String: height,
    ])
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
    writer.startSession(atSourceTime: .zero)

    for (index, url) in images.enumerated() {
        let deadline = Date().addingTimeInterval(5)
        while !input.isReadyForMoreMediaData && writer.status == .writing && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.005)
        }
        var buffer: CVPixelBuffer?
        guard input.isReadyForMoreMediaData, let pool = adaptor.pixelBufferPool,
              CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess,
              let pixels = buffer, let image = sourceImage(url) else {
            throw writer.error ?? CocoaError(.fileWriteUnknown)
        }
        CVPixelBufferLockBaseAddress(pixels, [])
        let context = CGContext(
            data: CVPixelBufferGetBaseAddress(pixels), width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(pixels),
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
        )
        context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        CVPixelBufferUnlockBaseAddress(pixels, [])
        guard context != nil, adaptor.append(pixels, withPresentationTime: CMTime(value: Int64(index), timescale: 15)) else {
            throw writer.error ?? CocoaError(.fileWriteUnknown)
        }
    }
    input.markAsFinished()
    let finished = DispatchSemaphore(value: 0)
    writer.finishWriting { finished.signal() }
    guard finished.wait(timeout: .now() + 15) == .success, writer.status == .completed else {
        throw writer.error ?? CocoaError(.fileWriteUnknown)
    }
    return images.count
}

func verifyMovie(_ path: URL, expectedFrames: Int) async throws {
    let asset = AVURLAsset(url: path)
    guard let track = try await asset.loadTracks(withMediaType: .video).first else {
        throw CocoaError(.fileReadCorruptFile)
    }
    let reader = try AVAssetReader(asset: asset)
    let output = AVAssetReaderTrackOutput(
        track: track, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB]
    )
    output.alwaysCopiesSampleData = false
    reader.add(output)
    guard reader.startReading() else { throw reader.error ?? CocoaError(.fileReadCorruptFile) }
    var decodedFrames = 0
    var width = 0
    var height = 0
    while let sample = output.copyNextSampleBuffer() {
        guard let frame = CMSampleBufferGetImageBuffer(sample) else { throw CocoaError(.fileReadCorruptFile) }
        width = CVPixelBufferGetWidth(frame)
        height = CVPixelBufferGetHeight(frame)
        decodedFrames += 1
    }
    guard reader.status == .completed, decodedFrames == expectedFrames else {
        throw reader.error ?? NSError(
            domain: "LevelReview", code: 1,
            userInfo: [NSLocalizedDescriptionKey: "Decoded \(decodedFrames) of \(expectedFrames) frames."]
        )
    }
    let duration = try await asset.load(.duration).seconds
    print("Verified H.264 video: \(decodedFrames) frames, \(width)x\(height), \(duration) seconds.")
}

do {
    let args = CommandLine.arguments
    if args.count == 3 {
        let output = URL(fileURLWithPath: args[2])
        let count = try writeMovie(frames: URL(fileURLWithPath: args[1]), output: output)
        try await verifyMovie(output, expectedFrames: count)
    } else if args.count == 4, args[1] == "--verify", let count = Int(args[3]) {
        try await verifyMovie(URL(fileURLWithPath: args[2]), expectedFrames: count)
    } else {
        print("Usage: swift tools/level_review/encode_recording.swift frames-directory output.mp4 | --verify movie.mp4 frame-count")
        exit(2)
    }
} catch {
    FileHandle.standardError.write(Data("Recording export failed: \(error)\n".utf8))
    exit(1)
}
