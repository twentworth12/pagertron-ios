//
//  CRTGlass.swift
//  Pagertron
//
//  Liquid Glass on iOS 26 and later. Ultra-thin material on iOS 18.5.
//

import SwiftUI

extension View {
    @ViewBuilder
    func crtGlass(cornerRadius: CGFloat = 8) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if #available(iOS 26.0, *) {
            self
                .background(CRT.orange.opacity(0.16), in: shape)
                .glassEffect(.regular, in: shape)
                .overlay(shape.stroke(CRT.orange, lineWidth: 2))
        } else {
            self
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(CRT.orange, lineWidth: 2))
        }
    }
}
