#!/bin/bash

mkdir -p ./KeyAutoClicker/Models
mkdir -p ./KeyAutoClicker/Services
mkdir -p ./KeyAutoClicker/Views

touch ./KeyAutoClicker/KeyAutoClickerApp.swift

# Models
touch ./KeyAutoClicker/Models/AppModels.swift
touch ./KeyAutoClicker/Models/AppSettings.swift

# Services
touch ./KeyAutoClicker/Services/AutomationService.swift
touch ./KeyAutoClicker/Services/AccessibilityService.swift

# Views
touch ./KeyAutoClicker/Views/ContentView.swift
touch ./KeyAutoClicker/Views/MacroListView.swift
touch ./KeyAutoClicker/Views/SequenceView.swift
touch ./KeyAutoClicker/Views/SettingsView.swift
touch ./KeyAutoClicker/Views/StatusBarView.swift

# Utils
touch ./KeyAutoClicker/Utils.swift

