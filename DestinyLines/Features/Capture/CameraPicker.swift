import SwiftUI
import UIKit

/// The system camera, as the original app used it (`ImagePicker.launchCameraAsync`).
///
/// A custom `AVCaptureSession` viewfinder was the previous design's approach; the system
/// picker is what this UI calls for, and it sidesteps the class of bug that shipped a
/// black preview — plus there is no aspect mismatch to correct, because the picker hands
/// back the full captured frame rather than a crop of a preview.
struct CameraPicker: UIViewControllerRepresentable {
    /// Called with the captured image, or nil if the user cancelled.
    let onCapture: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let controller = UIImagePickerController()
        controller.sourceType = .camera
        controller.cameraDevice = .rear
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onCapture: onCapture) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let onCapture: (UIImage?) -> Void

        init(onCapture: @escaping (UIImage?) -> Void) {
            self.onCapture = onCapture
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            onCapture(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCapture(nil)
        }
    }
}
