//
//  MockKeySequenceRecorderService.swift
//  KeyAutoClickerTests
//

import Combine
import Foundation
@testable import KeyAutoClicker

final class MockKeySequenceRecorderService: KeySequenceRecorderServiceProtocol {
    let modeSubject = CurrentValueSubject<KeySequenceRecorderMode, Never>(.idle)
    let stepsSubject = CurrentValueSubject<[SequenceStep], Never>([])

    var mode: KeySequenceRecorderMode { modeSubject.value }
    var modePublisher: AnyPublisher<KeySequenceRecorderMode, Never> {
        modeSubject.eraseToAnyPublisher()
    }
    var capturedStepsPublisher: AnyPublisher<[SequenceStep], Never> {
        stepsSubject.eraseToAnyPublisher()
    }

    var startContinuousCallCount = 0
    var startSingleCallCount = 0
    var stopCallCount = 0
    var cancelCallCount = 0
    var stopResult: [SequenceStep] = []
    private var singleCompletion: ((SequenceStep) -> Void)?

    func startContinuousRecording() {
        startContinuousCallCount += 1
        stepsSubject.send([])
        modeSubject.send(.continuous)
    }

    func startSingleCapture(completion: @escaping (SequenceStep) -> Void) {
        startSingleCallCount += 1
        singleCompletion = completion
        modeSubject.send(.singleCapture)
    }

    func stopRecording() -> [SequenceStep] {
        stopCallCount += 1
        modeSubject.send(.idle)
        stepsSubject.send(stopResult)
        return stopResult
    }

    func cancelRecording() {
        cancelCallCount += 1
        singleCompletion = nil
        modeSubject.send(.idle)
        stepsSubject.send([])
    }

    func completeSingleCapture(with step: SequenceStep) {
        let completion = singleCompletion
        singleCompletion = nil
        modeSubject.send(.idle)
        completion?(step)
    }

    func reset() {
        startContinuousCallCount = 0
        startSingleCallCount = 0
        stopCallCount = 0
        cancelCallCount = 0
        stopResult = []
        singleCompletion = nil
        modeSubject.send(.idle)
        stepsSubject.send([])
    }
}
