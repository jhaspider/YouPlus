import SwiftUI
import UIKit
import ImageIO

/// SwiftUI wrapper over `UIImageView` that animates a GIF decoded from raw
/// bytes (SPEC §8 "GIFs"). No third-party deps — `ImageIO` ships with the
/// SDK. Reduce Motion → renders only the first frame.
struct AnimatedGIFView: UIViewRepresentable {
    let data: Data
    let playsAnimation: Bool

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.contentMode = .scaleAspectFill
        view.clipsToBounds = true
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return view
    }

    func updateUIView(_ view: UIImageView, context: Context) {
        if playsAnimation {
            view.image = Self.animatedImage(from: data) ?? Self.firstFrame(from: data)
        } else {
            view.image = Self.firstFrame(from: data)
        }
    }

    // MARK: - decoding

    private static func animatedImage(from data: Data) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let count = CGImageSourceGetCount(source)
        guard count > 0 else { return nil }
        var frames: [UIImage] = []
        frames.reserveCapacity(count)
        var totalDuration: Double = 0
        for i in 0..<count {
            guard let cg = CGImageSourceCreateImageAtIndex(source, i, nil) else { continue }
            frames.append(UIImage(cgImage: cg))
            totalDuration += frameDuration(at: i, in: source)
        }
        guard !frames.isEmpty else { return nil }
        if totalDuration <= 0 { totalDuration = Double(frames.count) * 0.1 }
        return UIImage.animatedImage(with: frames, duration: totalDuration)
    }

    private static func firstFrame(from data: Data) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let cg = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { return nil }
        return UIImage(cgImage: cg)
    }

    private static func frameDuration(at index: Int, in source: CGImageSource) -> Double {
        guard let props = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [String: Any],
              let gif = props[kCGImagePropertyGIFDictionary as String] as? [String: Any]
        else { return 0.1 }
        if let delay = gif[kCGImagePropertyGIFUnclampedDelayTime as String] as? Double, delay > 0 {
            return delay
        }
        if let delay = gif[kCGImagePropertyGIFDelayTime as String] as? Double, delay > 0 {
            return delay
        }
        return 0.1
    }
}
