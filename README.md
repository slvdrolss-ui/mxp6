# mxp6_inventory

انفنتوري FiveM بواجهة NUI بنفس شكل التصميم المطلوب: شبكة خانات مع شريط الوزن،
خانات PRIMARY / SECONDARY للأسلحة، ثلاث خانات QUICK USE (3/4/5)، وخانة GEAR.
يعمل standalone، ويكتشف ESX أو QBCore تلقائياً إذا كانوا موجودين.

A grid based FiveM inventory (NUI) — weapon hand slots, quick use slots, gear
slot, weight bar, drag & drop, stacking, splitting, ground drops and stashes.
Standalone with an automatic ESX / QBCore bridge.

## التثبيت / Install

1. حط المجلد في `resources/[mxp6]/mxp6_inventory`.
2. أضف في `server.cfg`:

```cfg
ensure mxp6_inventory
```

3. للتخزين في قاعدة البيانات (اختياري): شغّل `sql/inventory.sql` وخلّي
   `Config.Persistence = 'oxmysql'` في `shared/config.lua`. الافتراضي `kvp`
   يخزّن في ملفات JSON داخل المورد بدون أي dependency.

## الاستخدام / Usage

| الإجراء | الطريقة |
| --- | --- |
| فتح الانفنتوري | `I` (يتغيّر من `Config.OpenKey`) |
| نقل / تبديل عنصر | سحب وإفلات |
| تقسيم ستاك | `Shift` + سحب، ثم اكتب الكمية |
| استخدام عنصر | كليك يمين |
| تجهيز سلاح | كليك يمين على السلاح، أو مفتاح `1` / `2` |
| Quick use | `3` / `4` / `5` |
| رمي عنصر على الأرض | سحب العنصر خارج الشبكة |
| فتح ستاش قريب | `E` عند إحداثيات الستاش |
| إغلاق | `Esc` |

## الإعدادات / Config

`shared/config.lua`

- `Config.Columns` / `Config.Rows` — حجم الشبكة (الافتراضي 5×6 = 30 خانة).
- `Config.PlayerMaxWeight` — أقصى وزن للاعب (يظهر في `19.76/100`).
- `Config.SpecialSlots` — خانات الأسلحة و quick use و gear، وأي نوع تقبله كل خانة.
- `Config.Stashes` — الستاشات (label / slots / maxWeight / coords).
- `Config.Persistence` — `kvp` أو `oxmysql`.

## العناصر / Items

`shared/items.lua`

```lua
water = {
    label = 'Water',
    weight = 0.5,
    stack = 12,
    rarity = 'common',   -- لون الحد العلوي للخانة، من Config.Rarities
    image = 'water.png', -- web/images/water.png
    usable = true,
    type = 'item'        -- item | weapon | gear | ammo
}
```

صور العناصر تنحط في `web/images/` بنفس اسم `image`. إذا الصورة ناقصة تظهر
تسمية العنصر داخل الخانة بدل الصورة.

## الربط مع سكربتات ثانية / Exports

```lua
exports.mxp6_inventory:addItem(source, 'bandage', 2)
exports.mxp6_inventory:removeItem(source, 'bandage', 1)
exports.mxp6_inventory:getItemCount(source, 'bandage')
exports.mxp6_inventory:canCarryItem(source, 'drill', 1)
exports.mxp6_inventory:openStash(source, 'police_locker')
```

وحدث للاستخدام:

```lua
AddEventHandler('mxp6:itemUsed', function(src, name, metadata)
    if name == 'bandage' then
        -- heal logic
    end
end)
```

## أوامر أدمن / Admin commands

- `/giveitem <id> <item> <count>` (ace: `command.giveitem`)
- `/clearinv <id>` (ace: `command.clearinv`)
