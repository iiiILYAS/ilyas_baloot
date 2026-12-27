# baloot_table

Copy `baloot_table.png` into the pictures of your inventory, then add the item once.

## ox_inventory (QBX, ESX, ox_core, ND)

`ox_inventory/data/items.lua`, picture in `ox_inventory/web/images`

```lua
['baloot_table'] = {
    label = 'Baloot Table',
    weight = 3000,
    stack = false,
    close = true,
    consume = 0,
    description = 'A low table, a carpet and a deck of cards.',
    client = { image = 'baloot_table.png', export = 'ilyas_baloot.useTable' },
},
```

## QB (qb-inventory, ps-inventory, lj-inventory ...)

`qb-core/shared/items.lua`, picture in `qb-inventory/html/images`

```lua
baloot_table = { name = 'baloot_table', label = 'Baloot Table', weight = 3000, type = 'item', image = 'baloot_table.png', unique = true, useable = true, shouldClose = true, description = 'A low table, a carpet and a deck of cards.' },
```

## ESX without ox_inventory

```sql
INSERT INTO `items` (`name`, `label`, `weight`, `rare`, `can_remove`) VALUES ('baloot_table', 'Baloot Table', 3, 0, 1);
```

Sell it in any shop, or give it to a player with the giveitem command of your server.
