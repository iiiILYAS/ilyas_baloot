# بلوت المجلس · Majlis Baloot

by **ILYAS** · X: [@noxler0](https://x.com/noxler0) · Discord: https://discord.gg/JcHDQEZchd

<div dir="rtl">

طاولة بلوت كاملة داخل اللعبة. الورق والكلام والنشرة كلها مجسمات 3D على الطاولة.

### وش فيه

- بلوت كامل: حكم، صن، أشكال، دبل وثري وفور وقهوة، مشاريع، بلوت، كبوت، واللعب إلى 152
- الناقص يلعب مكانه بوت، وتقدر تجلس مكان البوت وسط اللعب
- جلسة عربية بحركات خاصة بالسكربت: تربيعة، الورق في اليد، رمية، وضربة على الطاولة
- البوتات بنفس جسم اللاعبين، أسماؤهم ووجوههم ولبسهم من الكونفق
- خيارات التارقت بالإنجليزي، وتتغير للعربي من `Config.TargetLang`
- الضربة: اضغط مطوّل على الورقة وفكها
- إشارات للخوي: G يفتح لك 8 إشارات. خويك يشوفها واضحة، والخصم يشوف حركة جسمك بس. لو لاحظك يضغط "كشفتك!"
- وضع تعليم للي ما يعرف يلعب
- الطاولة ايتم في الحقيبة، تحطها وتشيلها

### التركيب

1. حط مجلد `ilyas_baloot` في `resources` ولا تغير اسمه
2. أضف الايتم من ملف `install/items.md` وانسخ صورته لصور الحقيبة
3. اكتب `ensure ilyas_baloot` في `server.cfg` تحت الفريم ورك والحقيبة
4. شغل السيرفر من جديد، وادخل من جديد عشان تتحمل المجسمات

### يشتغل مع

QBX، QB، ESX، ox_core، ND، أو بدون فريم ورك. ومع ox_inventory وحقائب QB و ESX. ومع ox_target و qb-target أو بزر E.
لو عندك شي خاص فيك عدله من مجلد `bridge`.

### الأزرار

| الزر | وش يسوي |
|---|---|
| الماوس أو الأسهم و Enter | تختار الورقة وترميها |
| ضغط مطوّل | ضربة |
| G | إشارات للخوي |
| H | وضع التعليم |
| V | تغيير الكاميرا |
| TAB | النشرة |
| F | تقوم من الطاولة |

</div>

---

A full Saudi baloot table inside the game. Cards, calls and the score sheet are 3D pieces on the table.

### Features

- Complete rules: hokm, sun, ashkal, double to gahwa, projects, baloot, kaboot, played to 152
- Bots fill empty places, and a player can take the place of a bot in the middle of a game
- Own animations: sitting cross-legged with the cards in the hands, putting a card down, slamming it
- The bots have the same body as the players. Names, faces and clothes are in the config
- The target options are in English, `Config.TargetLang` changes them to Arabic
- Hold a card and let go to slam it
- Signs for your partner (G): he sees the sign, the others only see your body move and can call you out
- A teaching mode for beginners
- The table is an item: put it down, pick it up

### Install

1. Put the folder `ilyas_baloot` into `resources`, keep its name
2. Add the item from `install/items.md` and copy its picture to your inventory
3. Add `ensure ilyas_baloot` to `server.cfg`, below the framework and the inventory
4. Restart the server and join again, so the models are downloaded

Needs OneSync and server build 7290 or newer.

### Works with

QBX, QB, ESX, ox_core, ND, or no framework. ox_inventory and the QB / ESX inventories. ox_target, qb-target or the E key.
Everything that belongs to a framework is in the folder `bridge`.

**No inventory?** Set `Config.Command = 'baloot'` for staff, or call `exports.ilyas_baloot:giveTable(source)` from your own script.

### Credits

- Script, models and cards: ILYAS
- Sounds: [Kenney](https://kenney.nl) Casino Audio, CC0
- Font: Tajawal, SIL Open Font License (`web/OFL.txt`)

The terms are in `LICENSE`.
