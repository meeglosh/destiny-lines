import Testing
import UIKit
import SwiftUI
@testable import DestinyLines

@MainActor
struct ImageProcessorTests {
    // The camera-through-guide transparency test lived here. It is gone with the custom
    // viewfinder: capture now uses UIImagePickerController, which draws no overlay of
    // ours over the feed, so the class of bug it guarded (an opaque overlay hiding the
    // camera, shipped in build 2) cannot occur. Restore it alongside any future custom
    // viewfinder.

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
