//
//  FormatCPS.swift
//  KeyAutoClicker
//
//  Created by Henry Abrahamsen on 10/31/25.
//

func formatCPS(delayMS value: Double) -> String {
    LocalizedFormat.cpsValue(delayMS: value)
}
