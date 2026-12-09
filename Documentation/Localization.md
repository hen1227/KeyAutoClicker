# Localization

The app uses `KeyAutoClicker/Localizable.xcstrings`. English is the source language; Spanish, French, Japanese, Simplified Chinese (`zh-Hans`), and Traditional Chinese (`zh-Hant`) are included in the app bundle. macOS selects a localization from the user's preferred app languages.

## Chinese translation conventions

Simplified Chinese uses mainland terminology. Traditional Chinese uses Taiwan terminology, including macOS setting names. The Traditional Chinese localization also serves other Traditional Chinese regions; it does not provide a separate Hong Kong vocabulary.

| English | Simplified Chinese | Traditional Chinese |
| --- | --- | --- |
| Macro | 宏 | 巨集 |
| Mouse Click | 鼠标点击 | 滑鼠點按 |
| Key Sequence | 按键序列 | 按鍵序列 |
| Shortcut | 快捷键 | 快速鍵 |
| Modifier key | 修饰键 | 變更鍵 |
| Cursor | 指针 | 游標 |
| Settings | 设置 | 設定 |
| Accessibility | 辅助功能 | 輔助使用 |
| Privacy & Security | 隐私与安全性 | 隱私權與安全性 |
| Edge Limits | 边缘停止区域 | 邊緣停止區域 |
| Characters | 字符 | 字元 |
| Import / Export | 导入 / 导出 | 輸入 / 輸出 |

The permission instructions follow the setting names in Apple's [Simplified Chinese macOS guide](https://support.apple.com/zh-cn/guide/mac-help/mchl211c911f/mac) and [Traditional Chinese macOS guide](https://support.apple.com/zh-tw/guide/mac-help/mchl211c911f/mac).

- Use concise, direct instructions. The supporter screen retains the English copy's friendly tone.
- Keep KeyAutoClicker, App Store, GitHub, file extensions, sound names, and keyboard legends such as Tab, Return, Enter, Home, and End recognizable.
- Translate milliseconds, pixels, and clicks per second in visible labels. Keyboard shortcut symbols and numerical multipliers stay unchanged.
- Chinese counts use the same grammar for one and many, but both source entries must be translated.
- Preserve format specifiers and their types. Coordinate descriptions use positional specifiers because the Chinese sentence places the location first: `%@ at (%lld, %lld)` becomes `在 (%2$lld, %3$lld) %1$@`.
- Existing user-created macro names and text are content, not localization keys. Only newly generated default names use the selected language.

## Verification

`LocalizationTests` checks every supported language for missing, empty, untranslated, or obsolete catalog entries, compatible format specifiers, composed messages, and counts. It also checks compiled Chinese coordinate formatting and regional language selection.

```sh
xcodebuild -project KeyAutoClicker.xcodeproj -scheme KeyAutoClicker test \
  -only-testing:KeyAutoClickerTests/LocalizationTests
```

`ChineseLocalizationUITests` launches each Chinese variant using the existing isolated UI-test macro storage. It checks the main window, mouse editor, sequence toolbar, supporter screen, and settings, and saves screenshots in the Xcode test result. Tests disable window restoration for their own launches and tell AppKit not to interpret language argument values as documents to open.

```sh
xcodebuild -project KeyAutoClicker.xcodeproj -scheme KeyAutoClicker test \
  -only-testing:KeyAutoClickerUITests/ChineseLocalizationUITests \
  -parallel-testing-enabled NO
```

Automated checks verify coverage and behavior, not linguistic fluency. The Chinese copy was authored by Codex and has not had an independent native-speaker review. A reviewer can compare each English catalog key with its two Chinese translations and review the UI-test screenshots for context.

## App Store purchase metadata

The live supporter product's name and description come from StoreKit, so they must also be localized in App Store Connect. The bundled catalog supplies localized fallback text but cannot change the live product metadata. No App Store Connect changes are made by this repository update.

For the one-time supporter purchase, use:

| Field | Simplified Chinese | Traditional Chinese |
| --- | --- | --- |
| Display name | 支持 KeyAutoClicker | 支持 KeyAutoClicker |
| Description | 一次性打赏，支持 KeyAutoClicker 的持续开发。 | 一次性贊助，支持 KeyAutoClicker 的持續開發。 |

macOS panels and StoreKit purchase sheets supply their own localized system text. System-provided error details may depend on the user's system language.
