# بلوت المجلس · Majlis Baloot

![بلوت المجلس](docs/table.jpg)

**by ILYAS** · [X @noxler0](https://x.com/noxler0) · [Discord](https://discord.gg/JcHDQEZchd) · [Download / تحميل](../../releases/latest)

<!-- الفيديو: افتح هذا الملف من موقع GitHub، اضغط Edit، واسحب المقطع هنا -->

<div dir="rtl">

طاولة بلوت كاملة داخل FiveM. الورق، والكلام، والنشرة، وكل شي على الطاولة مجسمات 3D. مجاني.

## وش فيه

- بلوت كامل: حكم، صن، أشكال، دبل وثري وفور وقهوة، مشاريع، بلوت، كبوت، واللعب إلى 152
- جلسة عربية بحركات خاصة بالسكربت: تربيعة، الورق في اليد، رمية، وضربة على الطاولة
- إشارات للخوي: يشوفها هو واضحة، والخصم يشوف حركة جسمك بس، ويقدر يكشفك
- الناقص يلعب مكانه بوت، وتقدر تجلس مكانه وسط اللعب
- وضع تعليم للي ما يعرف يلعب
- الطاولة ايتم في الحقيبة، تحطها وين ما تبي وتشيلها

| | |
|---|---|
| ![](docs/pieces.jpg) | ![](docs/paper.jpg) |
| ![](docs/rug.jpg) | ![](docs/signs.jpg) |

## التركيب

1. حمّل الملف من [هنا](../../releases/latest) وفك الضغط
2. حط مجلد `ilyas_baloot` في `resources` ولا تغير اسمه
3. أضف الايتم من ملف `install/items.md` وانسخ صورته لصور الحقيبة
4. اكتب `ensure ilyas_baloot` في `server.cfg` تحت الفريم ورك والحقيبة
5. شغل السيرفر من جديد، وادخل من جديد عشان تتحمل المجسمات

يحتاج OneSync، وسيرفر 7290 أو أحدث.

## يشتغل مع

QBX، QB، ESX، ox_core، ND، أو بدون فريم ورك. ومع ox_inventory وحقائب QB و ESX. ومع ox_target و qb-target أو بزر E.
لو عندك شي خاص فيك عدله من مجلد `bridge`.

## الأزرار

| الزر | وش يسوي |
|---|---|
| الماوس أو الأسهم و Enter | تختار الورقة وترميها |
| ضغط مطوّل | ضربة |
| G | إشارات للخوي |
| H | وضع التعليم |
| V | تغيير الكاميرا |
| TAB | النشرة |
| F | تقوم من الطاولة |

## الكونفق

أسماء البوتات ووجوههم ولبسهم، وقت الدور، كم طاولة لكل لاعب، الألقاب، ولغة التارقت: كلها في `config.lua`.

## الشروط

استخدمه في سيرفرك وعدل عليه مثل ما تبي. ممنوع بيعه، أو إعادة رفعه، أو حذف اسم ILYAS. التفاصيل في [LICENSE](LICENSE).

لقيت مشكلة؟ افتح Issue هنا أو كلمني في الديسكورد.

</div>

---

A full Saudi baloot table for FiveM. The cards, the calls and the score sheet are 3D pieces on the table. Free.

## Features

- Complete rules: hokm, sun, ashkal, double to gahwa, projects, baloot, kaboot, played to 152
- Own animations: sitting cross-legged with the cards in the hands, putting a card down, slamming it
- Signs for your partner: he sees the sign, the others only see your body move and can call you out
- Bots fill empty places, and a player can take the place of a bot in the middle of a game
- A teaching mode for beginners
- The table is an item: put it down anywhere, pick it up

## Install

1. Download the [latest release](../../releases/latest) and unpack it
2. Put the folder `ilyas_baloot` into `resources`, keep its name
3. Add the item from `install/items.md` and copy its picture to your inventory
4. Add `ensure ilyas_baloot` to `server.cfg`, below the framework and the inventory
5. Restart the server and join again, so the models are downloaded

Needs OneSync and server build 7290 or newer.

## Works with

QBX, QB, ESX, ox_core, ND, or no framework. ox_inventory and the QB / ESX inventories. ox_target, qb-target or the E key.
Everything that belongs to a framework is in the folder `bridge`.

## Keys

| Key | |
|---|---|
| Mouse, or arrows and Enter | choose a card and play it |
| Hold | slam it |
| G | signs for your partner |
| H | teaching mode |
| V | camera |
| TAB | score sheet |
| F | stand up |

## License

Free to use and change on your own server. Do not sell it, upload it again or remove the name ILYAS. See [LICENSE](LICENSE).

Sounds: [Kenney](https://kenney.nl) Casino Audio, CC0. Font: Tajawal, SIL Open Font License.

The pictures on this page are renders of the models.
