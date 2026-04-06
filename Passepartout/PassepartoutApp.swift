//
//  PassepartoutApp.swift
//  Passepartout
//
//  Created by Ari Jaaksi on 17.9.2024.
// Copyright (C) 2024 Ari Jaaksi. All rights reserved.
// Licensed under GPLv3 or a commercial license.
// See LICENSE.txt for details or contact [ari@slowlight.art] for commercial licensing.
//
import SwiftUI
import PhotosUI

struct ContentView: View {
    @State private var showImagePicker = false
    @State private var selectedImage: UIImage?
    @State private var imageSaved = false
    @State private var borderPercentage: CGFloat = UserDefaults.standard.object(forKey: "borderPercentage") as? CGFloat ?? 3.6 // Default value 4%
    @State private var message: String?
    @State private var selectedBorderColor: BorderColor = BorderColor(rawValue: UserDefaults.standard.string(forKey: "borderColor") ?? "White Border") ?? .white // Default selection

    enum BorderColor: String, CaseIterable {
        case white = "White Border"
        case black = "Black Border"
        case grey = "Grey Border"
    }

    var body: some View {
        ZStack {
            // Light grey background
            Color(UIColor(white: 0.95, alpha: 1.0)) // Very light grey
                .edgesIgnoringSafeArea(.all) // Ensure the background fills the entire screen

            VStack {
                Spacer()
                
                // Draw the square with borders
                GeometryReader { geometry in
                    let totalWidth = geometry.size.width
                    let squareSize = totalWidth * (1 - (borderPercentage / 50.0)) // Dark grey square size
                    let greyAreaWidth = (totalWidth - squareSize) / 2 // Width for grey border

                    ZStack {
                        // Selected border color area (grey area around the square)
                        Color(getGreyColor())
                            .frame(width: totalWidth, height: totalWidth)

                        // Dark grey square
                        Rectangle()
                            .fill(Color(.darkGray)) // Changed to dark grey
                            .frame(width: squareSize, height: squareSize)
                            .padding(greyAreaWidth) // Center the square with the grey border
                    }
                    .frame(width: totalWidth, height: totalWidth) // Ensure the ZStack takes the full width
                }
                //.padding()
                .padding(.bottom, 30)

                // Radio buttons for border color selection
                VStack {
                    ForEach(BorderColor.allCases, id: \.self) { color in
                        HStack {
                            Image(systemName: selectedBorderColor == color ? "circle.fill" : "circle")
                                .foregroundColor(.black)
                                .onTapGesture {
                                    selectedBorderColor = color
                                    UserDefaults.standard.set(selectedBorderColor.rawValue, forKey: "borderColor") // Store border color
                                }
                            
                            Text(color.rawValue)
                                .padding(.top, 1)
                                .foregroundColor(.black)
                        }
                        .padding(.horizontal)
                    }
                }
                //.padding(.bottom, 20)

                // Slider and text for border percentage
                VStack {
                    Slider(value: $borderPercentage, in: 0...15, step: 0.1)
                        //.padding()
                        .accentColor(.blue)
                        .onChange(of: borderPercentage) { newValue in
                            UserDefaults.standard.set(newValue, forKey: "borderPercentage") // Store border percentage
                        }
                    Text("Passepartout Border Width: \(borderPercentage, specifier: "%.1f")%")
                        .padding()
                        .foregroundColor(.black)
                }
                .padding(.bottom, 20)

                // Select Image button
                Button(action: {
                    showImagePicker = true
                }) {
                    Text("Select Image")
                        .font(.title)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
                .padding()

                // Flashing message
                if let message = message {
                    Text(message)
                        .font(.headline)
                        .foregroundColor(.green)
                        .transition(.opacity)
                        .animation(.easeInOut, value: message)
                }
            }
            .sheet(isPresented: $showImagePicker, content: {
                ImagePicker(selectedImage: $selectedImage, imageSaved: $imageSaved, borderPercentage: $borderPercentage, borderColor: selectedBorderColor, message: $message)
            })
            .onAppear {
                // Reset message when view appears
                message = nil
            }
        }
    }

    private func getGreyColor() -> UIColor {
        switch selectedBorderColor {
        case .white:
            return .white
        case .black:
            return .black
        case .grey:
            return .gray
        }
    }
}

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Binding var imageSaved: Bool
    @Binding var borderPercentage: CGFloat
    var borderColor: ContentView.BorderColor
    @Binding var message: String?

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        picker.allowsEditing = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.selectedImage = image
                addBorderAndSave(image)
            }
            picker.dismiss(animated: true)
        }

        func addBorderAndSave(_ image: UIImage) {
            var squareImage = image

            // If the image is not square, make it square by adding padding
            if image.size.width != image.size.height {
                squareImage = makeSquare(image)
            }

            // Now that the image is square, apply the border logic
            let longestSide = max(squareImage.size.width, squareImage.size.height)
            let borderSize = longestSide * (parent.borderPercentage / 100.0)

            let newSize = CGSize(width: squareImage.size.width, height: squareImage.size.height)
            UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0) // Ensure 1x scaling

            // Fill the background with the selected border color
            let borderColor: UIColor
            switch parent.borderColor {
            case .white:
                borderColor = .white
            case .black:
                borderColor = .black
            case .grey:
                borderColor = .gray
            }

            borderColor.setFill()
            UIRectFill(CGRect(origin: .zero, size: newSize))

            // Draw the image inside the borders
            let imageRect = CGRect(x: borderSize, y: borderSize, width: squareImage.size.width - borderSize * 2, height: squareImage.size.height - borderSize * 2)
            squareImage.draw(in: imageRect)

            let newImage = UIGraphicsGetImageFromCurrentImageContext()
            UIGraphicsEndImageContext()

            if let newImage = newImage {
                saveImage(newImage)
            }
        }

        func makeSquare(_ image: UIImage) -> UIImage {
            let originalWidth = image.size.width
            let originalHeight = image.size.height

            // Determine the new size (the largest side will become the square size)
            let squareSize = max(originalWidth, originalHeight)
            let newSize = CGSize(width: squareSize, height: squareSize)

            UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)

            let borderColor: UIColor
            switch parent.borderColor {
            case .white:
                borderColor = .white
            case .black:
                borderColor = .black
            case .grey:
                borderColor = .gray
            }

            borderColor.setFill()
            UIRectFill(CGRect(origin: .zero, size: newSize))

            let xOffset = (squareSize - originalWidth) / 2.0
            let yOffset = (squareSize - originalHeight) / 2.0
            let drawingRect = CGRect(x: xOffset, y: yOffset, width: originalWidth, height: originalHeight)

            image.draw(in: drawingRect)

            let squareImage = UIGraphicsGetImageFromCurrentImageContext()
            UIGraphicsEndImageContext()

            return squareImage ?? image
        }

        func saveImage(_ image: UIImage) {
            PHPhotoLibrary.requestAuthorization { status in
                if status == .authorized {
                    let fileName = "Passe_\(UUID().uuidString).jpg"

                    PHPhotoLibrary.shared().performChanges({
                        let options = PHAssetResourceCreationOptions()
                        options.shouldMoveFile = true

                        if let imageData = image.jpegData(compressionQuality: 1.0) {
                            let creationRequest = PHAssetCreationRequest.forAsset()
                            let tempDirectory = NSTemporaryDirectory()
                            let tempFilePath = tempDirectory.appending(UUID().uuidString + ".jpg")
                            let tempURL = URL(fileURLWithPath: tempFilePath)

                            try? imageData.write(to: tempURL)
                            creationRequest.addResource(with: .photo, fileURL: tempURL, options: options)
                        }
                    }, completionHandler: { success, error in
                        if success {
                            DispatchQueue.main.async {
                                self.parent.imageSaved = true
                                self.parent.message = "Passepartout added, new image created"
                            }
                        } else if let error = error {
                            print("Failed to save image: \(error.localizedDescription)")
                        }
                    })
                }
            }
        }
    }
}


@main
struct LongExposureApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

