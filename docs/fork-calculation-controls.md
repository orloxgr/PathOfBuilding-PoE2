# Fork calculation controls

Run the executable under `runtime/` to use the development checkout. Its builds and settings are separate from an installed copy of PoB. Import a copy of a build when comparing the two.

## Fissures and Earthshatter

The Calcs tab shows the average number of primary fissures per creation event and the average number of additional branching events per fissure. Surpassing chance is not capped at 100%. These counts do not assume that every fissure or branch hits the same enemy, so allocating Ruination does not automatically multiply single-target DPS.

Tree node, item and gem comparison tooltips also show changes to these counts and fissure skill duration. The comparison uses the selected main skill: select Earthshatter to see fissure changes, a Warcry to see recovery per Warcry, or a remnant skill to see remnant changes. Stat differences in tree tooltips must be enabled (Ctrl+D toggles them). A change in branches describes coverage and event count; it does not establish additional damage to one enemy.

For Earthshatter, Calcs also shows the Earthen Pillar limit and lifetime. Set **Active Earthen Pillars** in Configuration to calculate the quality bonus to Hit damage. The count used by the bonus is capped at the gem's pillar limit. Pillar count is separate from the number of explosions hitting an enemy.

## Support gems

- **Concussive Runes:** select its Runic Shockwave in the supported skill's active-skill list. Damage per trigger and Runic Ward cost come from the game data. Set **Successful Runic Shockwaves per second** to calculate DPS. Count only successful Heavy Stun triggers for which the Ward cost was paid; the default is zero.
- **Infernal Empowerment:** select its Combust effect and set **Empowered killing blows per second**. Ordinary hits or kills by unempowered attacks do not count. The default is zero.
- **Combustion:** enable **Combustion buff active?** while its temporary buff is active. Its added Fire damage applies to Attacks.
- **Enraged Warcry:** Calcs shows the Rage cost of bypassing a cooldown. Enable **Spend Rage to bypass cooldown?** only when enough Rage is available for each use. Otherwise the natural cooldown remains in the calculation.
- **Tireless:** the expected number of empowered uses includes the chance not to consume an empowerment. For a 25% chance, an empowerment lasts an average of `1 / 0.75` uses.
- **Daresso's Passion:** the banner's active effect shows its reduced Glory requirement.
- **Remnant supports:** Calcs shows expected remnants per spawn, pickup-range modifier, lifetime, generation chances and Runic Ward recovered per remnant. Recovery per remnant includes Remnant Potency; the additional-spawn chance does not multiply recovery from an individual pickup.

## Conditional passives

Urgent Call shows Life and Mana recovered per Warcry use. Made to Last contributes recovery from prevented Physical damage to the Recoup calculation, rather than treating it as Life regeneration.

Chance to Maim is shown separately from the enemy's current state. Enable **Is the enemy Maimed?** to apply Maim's debuff effects. For Crushing Blows, **Is the enemy Primed for Stun?** records the required target state; the calculation does not assume permanent Heavy Stun uptime.
