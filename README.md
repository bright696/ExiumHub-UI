# ExiumHub UI Library v2.0

**ExiumHub UI**, Roblox için tasarlanmış, harici bağımlılığı olmayan, tek dosya (`loadstring`) ile GitHub üzerinden doğrudan çalıştırılabilen modern **Obsidian Dark & Liquid Glass** UI kütüphanesidir.

Mevcut **Obsidian / Linoria API** yapısıyla (%100 drop-in) tam uyumludur; ek olarak **830+ gerçek Lucide PNG ikonu**, **gerçek HD Discord PNG kartı**, **yumuşak tema geçişi (Theme Morphing)**, **dış gölge + ambient glow**, **kayan sekme göstergesi**, **3D karakter/model Viewport önizleme**, **yerleşik ExiumHub Key Sistemi**, **daraltılabilir sidebar**, **bildirim geçmişi merkezi**, **sağ tıkla Favorilere Sabitle**, **responsive mobil düzen**, **EN/TR çoklu dil** ve **Loading Splash ekranı** içerir.

---

## Tek Satırla Tüm Özellikleri Dene (Full v2.0 Demo)

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/bright696/ExiumHub-UI/main/examples/Demo.lua?t=" .. tostring(os.time())))()
```

---

## Hızlı Başlangıç (`loadstring`)

Depoyu kendi GitHub hesabına yükledikten sonra tek satırda kullanabilirsin:

```lua
local repo = "https://raw.githubusercontent.com/bright696/ExiumHub-UI/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Toggles = Library.Toggles
local Options = Library.Options

local Window = Library:CreateWindow({
    Title = "ExiumHub",
    Footer = "v1.0 • Online",
    Icon = "terminal",
    Center = true,
    AutoShow = true,
    Resizable = true,
})

local MainTab = Window:AddTab("Main", "home")
local Box = MainTab:AddLeftGroupbox("Controls", "zap")

Box:AddToggle("MyToggle", { Text = "Enable Feature", Default = false })
Box:AddSlider("MySlider", { Text = "Speed", Default = 25, Min = 1, Max = 100, Rounding = 0 })
Box:AddButton("Notify", function()
    Library:Notify({ Title = "ExiumHub", Description = "Hello world!", Type = "Success", Time = 3 })
end)
```

---

## Mevcut Scriptlerden Tek Satırda Geçiş

Halihazırda `Library.lua`, `addons/ThemeManager.lua`, `addons/SaveManager.lua` yapısını kullanan tüm scriptlerde sadece `repo` URL'sini değiştirmen yeterli:

```lua
-- Eski:
-- local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"

-- Yeni:
local repo = "https://raw.githubusercontent.com/bright696/ExiumHub-UI/main/"
```

Desteklenen uyumlu API'ler:
- `Library:CreateWindow(...)`, `Library.Toggles`, `Library.Options`, `Library.ToggleKeybind`
- `Window:AddTab(name, icon)`
- `Tab:AddLeftGroupbox`, `Tab:AddRightGroupbox`, `Tab:AddFullGroupbox`, `Tab:AddLeftTabbox`, `Tab:AddRightTabbox`
- `AddToggle`, `AddCheckbox`, `AddSlider`, `AddRangeSlider`, `AddDropdown` (`Multi`, `Searchable`, `SpecialType = "Player" | "Team"`), `AddInput`, `AddButton` (zincirlenebilir çift buton + `DoubleClick` + `Risky`), `AddLabel`, `AddParagraph`, `AddDivider`, `AddColorPicker`, `AddKeyPicker`, `AddDependencyBox` (`SetupDependencies`)
- `Library:Notify`, `Library:Dialog`, `Library:Unload`, `Library:OnUnload`
- `ThemeManager` & `SaveManager`

---

## Öne Çıkan Özellikler

| Kategori | Özellikler |
|---|---|
| **Görsel Tasarım** | ExiumHub marka paleti (`#090b10` / `#6366f1` → `#3b82f6`), **Liquid Glass** çift bevel optik modu, isteğe bağlı `AcrylicBlur`, 11 hazır tema (`Exium`, `Exium Liquid Glass`, `Midnight`, `Crimson`, `Emerald`, `Amethyst`, `Sunset`, `Monochrome`, `Nord`, `Catppuccin`, `Light`) |
| **Pencere & Navigasyon** | Sürüklenebilir başlık, köşeden boyutlandırma (`Resizable`), küçültme (`−`), sol sidebar bölüm başlıkları (`AddTabSection`), canlı profil kartı, **canlı arama çubuğu**, **`Ctrl+K` Command Palette** |
| **Bileşenler (18+)** | `Toggle`, `Checkbox`, `Slider` *(sayıya tıklayıp klavyeden yazma!)*, `RangeSlider`, `Dropdown` *(Single/Multi/Aramalı/Canlı Player & Team)*, `Input`, `Button` *(çift buton & onaylı DoubleClick)*, `Label`, `Paragraph`, `Divider`, `ColorPicker` *(2D HSV + Alpha + Hex + Swatch)*, `KeyPicker` *(Toggle/Hold/Always + Mouse tuşları)*, `ProgressBar`, `StatCard`, `Badge`, `Segmented`, `CodeBlock`, `PlayerCard`, `Image`, `DependencyBox` |
| **HUD & Sistemler** | Animasyonlu Toast bildirimler *(4 tip + geri sayım barı + hover-pause + aksiyon butonları)*, Modal onay/prompt diyalogları, sürüklenebilir **Watermark (FPS/Ping)**, **Active Keybinds HUD**, **Mobil Floating Pill** butonu, **DPI Scale (%75–%140)**, opsiyonel UI ses efektleri |
| **Config & Tema** | `ThemeManager` (canlı renk değiştirme, özel tema kaydetme/yükleme) + `SaveManager` (JSON config kaydetme, Autoload, **Panodan JSON Export/Import**) |

---

## Geliştirme & Derleme (Build)

Kaynak kodlar modüler olarak `src/` altındadır. Değişiklik yaptıktan sonra tek dosya `Library.lua` çıktısını yeniden oluşturmak için:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build.ps1
```

## Proje Yapısı

```text
ExiumHub-UI/
├── Library.lua                 # Tek dosya bundle (GitHub raw loadstring hedefi)
├── addons/
│   ├── ThemeManager.lua        # Tema yöneticisi eklentisi
│   └── SaveManager.lua         # Config / JSON kayıt yöneticisi eklentisi
├── src/
│   ├── Core/                   # Services, Utility, Themes, Icons
│   ├── Systems/                # Notifications, Tooltip, Dialog, Overlays, Popovers
│   ├── Components/             # Elements (18+ bileşen), Containers (Window/Tab/Groupbox)
│   └── Init.lua                # Ana giriş noktası
├── scripts/
│   └── build.ps1               # src/ -> Library.lua paketleyici
└── examples/
    └── Showcase.lua            # Tüm bileşenleri gösteren tam örnek script
```
