import CoreImage
import CoreImage.CIFilterBuiltins
import Metal
import UIKit

/// Zero-lag GPU-accelerated image enhancer backed by a single shared Metal CIContext.
/// Implements 6 viral portrait, film, and food color grading recipes for iPhone Pro cameras.
final class RealtimeFilterEngine: @unchecked Sendable {
    static let shared = RealtimeFilterEngine()

    private let context: CIContext

    private init() {
        if let device = MTLCreateSystemDefaultDevice() {
            context = CIContext(mtlDevice: device, options: [.cacheIntermediates: false])
        } else {
            context = CIContext(options: [.useSoftwareRenderer: false])
        }
    }

    func apply(preset: ColorPreset, to imageData: Data) -> Data {
        guard preset != .original,
              let inputImage = CIImage(data: imageData, options: [.applyOrientationProperty: true])
        else {
            return imageData
        }

        let outputImage = filteredImage(inputImage, preset: preset)
        guard let cgImage = context.createCGImage(outputImage, from: outputImage.extent) else {
            return imageData
        }
        let uiImage = UIImage(cgImage: cgImage)
        return uiImage.jpegData(compressionQuality: 0.94) ?? imageData
    }

    private func filteredImage(_ input: CIImage, preset: ColorPreset) -> CIImage {
        switch preset {
        case .original:
            return input

        case .clearJapan:
            return grade(input, ev: 0.22, brightness: 0.03, contrast: 0.95, saturation: 1.05, tempX: 6350, tintY: 6, sharpen: 0.1)

        case .daisyKorea:
            return grade(input, ev: 0.18, brightness: 0.02, contrast: 0.93, saturation: 0.96, tempX: 6900, tintY: 4, sharpen: 0.0)

        case .fujiNC:
            return grade(input, ev: 0.06, brightness: 0.0, contrast: 1.12, saturation: 0.90, tempX: 6700, tintY: -3, sharpen: 0.2)

        case .pacificBlue:
            return grade(input, ev: 0.14, brightness: 0.02, contrast: 1.03, saturation: 1.14, tempX: 6050, tintY: 2, sharpen: 0.15)

        case .tastyCaramel:
            let vib = CIFilter.vibrance()
            vib.inputImage = input
            vib.amount = 0.34
            return grade(vib.outputImage ?? input, ev: 0.10, brightness: 0.02, contrast: 1.09, saturation: 1.14, tempX: 7150, tintY: -4, sharpen: 0.35)

        case .retroCCD:
            let graded = grade(input, ev: 0.12, brightness: 0.02, contrast: 1.07, saturation: 1.03, tempX: 7000, tintY: 5, sharpen: 0.0)
            let bloom = CIFilter.bloom()
            bloom.inputImage = graded
            bloom.radius = 6.0
            bloom.intensity = 0.22
            return bloom.outputImage?.cropped(to: input.extent) ?? graded
        }
    }

    private func grade(
        _ input: CIImage,
        ev: Float,
        brightness: Float,
        contrast: Float,
        saturation: Float,
        tempX: CGFloat,
        tintY: CGFloat,
        sharpen: Float
    ) -> CIImage {
        let exp = CIFilter.exposureAdjust()
        exp.inputImage = input
        exp.ev = ev

        let cc = CIFilter.colorControls()
        cc.inputImage = exp.outputImage
        cc.brightness = brightness
        cc.contrast = contrast
        cc.saturation = saturation

        let temp = CIFilter.temperatureAndTint()
        temp.inputImage = cc.outputImage
        temp.neutral = CIVector(x: 6500, y: 0)
        temp.targetNeutral = CIVector(x: tempX, y: tintY)

        guard sharpen > 0 else { return temp.outputImage ?? input }
        let sh = CIFilter.sharpenLuminance()
        sh.inputImage = temp.outputImage
        sh.sharpness = sharpen
        return sh.outputImage ?? input
    }
}
