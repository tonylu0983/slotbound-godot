# SLOTBOUND：命運輪盤防線（Godot 4.3 手機版專案）

使用 **Godot 4.3**（GL Compatibility 手機渲染器、直屏 `720×1280`）與專屬繪製的暗黑奇幻去背精靈美術打造的類 **Slotbound** Roguelike 自走棋防禦遊戲。

## 專案目錄結構

```
slotbound-godot/
├── project.godot          # Godot 4.3 直屏手機專案設定（已啟用觸控模擬與 Autoload）
├── export_presets.cfg     # Android APK (arm64-v8a) 與 Web PWA 匯出預設
├── shaders/
│   └── hero_ascend.gdshader # 3★ 分支戰甲換色、脈動靈氣外框、金屬流光與覺醒閃光 Shader
├── scenes/
│   └── main.tscn          # 主場景
├── scripts/
│   ├── game_data.gd       # 核心數值、5基礎/10進階職業FX配置、10烙印、15核心、自動存檔
│   ├── combat_vfx.gd      # 10種3★粒子奧義、轉職光柱儀式、劍氣弧光與投射物拖尾
│   ├── sfx.gd             # 音效池 + 手機震動 (Input.vibrate_handheld)
│   ├── ui_theme.gd        # 鍛造黃銅 × 黑曜石 UI 樣式系統
│   ├── unit_actor.gd      # 我方英雄節點（Shader換色、常駐靈氣粒子、前衝/躍起/殘影動畫）
│   ├── enemy_actor.gd     # 敵軍與首領節點（擊退傾仰、暈眩星標、Boss 範圍預警圈）
│   ├── battlefield.gd     # 2D 即時戰場（堡壘場景圖、3×3 互動佈陣格、技能粒子與震動）
│   ├── slot_machine.gd    # 3×3 命運拉霸機（去背符號圖、鎖定、微調、發光連線）
│   └── main.gd            # 完整遊戲流程、轉職即時Shader預覽、主畫面與聖殿永久強化
└── assets/
    ├── bg/                # arena_bg.png（城堡戰場）、title_key_art.png（主視覺）
    ├── sprites/           # 5 大英雄 + 5 種敵軍 + 2 大首領透明去背 PNG (512×512)
    ├── ui/                # 9 種拉霸符號 + 核心王冠 + 柔光粒子/弧光劍氣貼圖
    └── audio/             # 11 組遊戲音效 WAV
```

## 如何在 Godot 4.3 執行與打包到手機

1. 下載並開啟 **Godot 4.3+**（Standard 版本即可）。
2. 點選 **Import（匯入）** → 選擇 `slotbound-godot/project.godot`。
3. 按 **F5** 即可於直屏手機預覽視窗中遊玩測試。
4. 匯出至手機：
   - **Android APK**：至 `Project → Export → Android`，安裝 Android Export Template 與 Android SDK 後按 **Export Project** 即可輸出 `build/slotbound_mobile.apk`。
   - **iOS**：於 macOS 上新增 iOS Export Preset 匯出 Xcode 專案部署至 iPhone。
   - **手機網頁 PWA**：至 `Project → Export → Web` 匯出後放上 GitHub Pages / Vercel 即可直接用手機安裝到主畫面。
