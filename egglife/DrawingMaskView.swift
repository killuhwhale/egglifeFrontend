import Foundation
import UIKit
import SwiftUI
struct DrawingOverlayView: UIViewRepresentable {
    @Binding var maskBase64: String? // Use this to update the Base64 string for the mask

    func makeUIView(context: Context) -> DrawingMaskView {
        let view = DrawingMaskView()
        view.onComplete = { base64String in
            self.maskBase64 = base64String // Update the Base64 string when drawing completes
        }
        return view
    }

    func updateUIView(_ uiView: DrawingMaskView, context: Context) {
        // No additional updates required for now
    }
}

class DrawingMaskView: UIView {
    private var path = UIBezierPath()
    private var maskLayer = CAShapeLayer()
    var onComplete: ((String) -> Void)? // Closure to return the Base64 string
    private let canvasSize = CGSize(width: 300, height: 300)

    
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor.clear
        isMultipleTouchEnabled = false
        setupMaskLayer()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        backgroundColor = UIColor.clear
        isMultipleTouchEnabled = false
        setupMaskLayer()
    }

    private func setupMaskLayer() {
        maskLayer.fillColor = UIColor.clear.cgColor
        maskLayer.strokeColor = UIColor.white.cgColor
        maskLayer.lineWidth = 20.0
        maskLayer.frame = CGRect(x: 0, y: 0, width: 1024, height: 1024) // Hardcoded to 1024x1024
        maskLayer.lineCap = .round
        maskLayer.lineJoin = .round
        layer.addSublayer(maskLayer)
    }
    
    override func layoutSubviews() {
           super.layoutSubviews()
           // Enforce the mask layer size to 1024x1024
           maskLayer.frame = CGRect(x: 0, y: 0, width: 1024, height: 1024)
       }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        path.move(to: touch.location(in: self))
//        path.move(to: convertPointToCanvas(touch.location(in: self)))
        print("Start: \(touch.location(in: self)) - ")
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        path.addLine(to: touch.location(in: self))
//        path.addLine(to: convertPointToCanvas(touch.location(in: self)))
        maskLayer.path = path.cgPath
        print("Moving: \(touch.location(in: self)) ")
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            // Create a 1024x1024 canvas for the mask
            UIGraphicsBeginImageContextWithOptions(canvasSize, false, 1.0)
            UIColor.clear.setFill()
            UIRectFill(CGRect(origin: .zero, size: canvasSize)) // Fill the background with transparency
            UIColor.white.setStroke()
            path.lineWidth = maskLayer.lineWidth * (canvasSize.width / bounds.width) // Scale the line width
            path.stroke()

            let mask = UIGraphicsGetImageFromCurrentImageContext()
            UIGraphicsEndImageContext()

            guard let pngData = mask?.pngData() else { return }
            let base64String = pngData.base64EncodedString()
            onComplete?(base64String) // Return the Base64 string
        }
    
   
    private func convertPointToCanvas(_ point: CGPoint) -> CGPoint {
           // Map the touch point to a 1024x1024 canvas
           let scaleX = canvasSize.width / 90
           let scaleY = canvasSize.height / 90
           return CGPoint(x: point.x * scaleX, y: point.y * scaleY)
       }
}
