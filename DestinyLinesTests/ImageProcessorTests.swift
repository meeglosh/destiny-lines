import Testing
import UIKit
import SwiftUI
@testable import DestinyLines

@MainActor
struct ImageProcessorTests {
    @Test func cameraGuideLeavesViewfinderTransparent() throws {
        let renderer = ImageRenderer(content: CameraGuideOverlay().frame(width: 863, height: 1822))
        renderer.scale = 1
        let image = try #require(renderer.uiImage?.cgImage)
        let width = image.width
        let height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = try #require(CGContext(data: &pixels, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        // Most of the entire painted viewfinder must transmit the native camera.
        // An opaque background (even when hidden by a blend mode) fails this check.
        var transparent = 0
        for y in 496..<1338 {
            for x in 108..<756 {
                if pixels[(y * width + x) * 4 + 3] < 64 { transparent += 1 }
            }
        }
        #expect(Double(transparent) / Double(648 * 842) > 0.75)
    }

    @Test func portraitViewfinderCropKeepsTheCenter() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let source = UIGraphicsImageRenderer(size: CGSize(width: 800, height: 400), format: format).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 800, height: 400))
            UIColor.green.setFill()
            context.fill(CGRect(x: 250, y: 0, width: 300, height: 400))
        }
        let cropped = ImageProcessor.crop(source, toAspect: 3.0 / 4.0)
        let image = try #require(cropped.cgImage)
        #expect(image.width == 300)
        #expect(image.height == 400)
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = try #require(CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        #expect(pixel[1] > 240)
        #expect(pixel[0] < 10)
    }

    @Test func rotatedPhotoProducesUprightPortraitCrop() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let source = UIGraphicsImageRenderer(size: CGSize(width: 800, height: 600), format: format).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 800, height: 600))
        }
        let rotated = UIImage(cgImage: try #require(source.cgImage), scale: 1, orientation: .right)
        let cropped = ImageProcessor.crop(rotated, toAspect: 3.0 / 4.0)
        #expect(cropped.imageOrientation == .up)
        #expect(abs(cropped.size.width / cropped.size.height - 0.75) < 0.002)
    }
}
