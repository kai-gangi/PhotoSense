//
//  PhotoDetailView.swift
//  PhotoSense
//
//  Created by GitHub Copilot
//

import SwiftUI
import Photos

struct PhotoDetailView: View {
    let localIdentifier: String
    @State private var image: UIImage?
    
    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .clipped()
            } else {
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .overlay(
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    )
            }
        }
        .onAppear {
            loadFullSizeImage()
        }
    }
    
    private func loadFullSizeImage() {
        print("Loading image for identifier: \(localIdentifier)")
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [localIdentifier], options: nil)
        print("Fetch result count: \(fetchResult.count)")
        
        guard let asset = fetchResult.firstObject else { 
            print("No asset found for identifier: \(localIdentifier)")
            return 
        }
        
        print("Found asset: \(asset)")
        let imageManager = PHImageManager.default()
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false
        
        imageManager.requestImage(for: asset, targetSize: CGSize(width: 400, height: 400), contentMode: .aspectFill, options: options) { (result, info) in
            print("Image request completed. Result: \(result != nil ? "Success" : "Failed")")
            if let info = info {
                print("Image request info: \(info)")
            }
            DispatchQueue.main.async {
                self.image = result
            }
        }
    }
}
