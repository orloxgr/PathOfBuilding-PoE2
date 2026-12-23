# Fork calculation controls

Run the executable under `runtime/` to use the development checkout. Its builds and settings are separate from an installed copy of PoB. Import a copy of a build when comparing the two.

## Fissures and Earthshatter

The Calcs tab shows the average number of primary fissures per creation event and the average number of additional branching events per fissure. Surpassing chance is not capped at 100%. These counts do not assume that every fissure or branch hits the same enemy, so ordinary Hit DPS and Full DPS are not automatically multiplied by allocating Ruination.

Tree node, item and gem comparison tooltips also show changes to these counts and fissure skill duration. The comparison uses the selected main skill: select Earthshatter to see fissure changes or a remnant skill to see remnant changes. Global Warcry recovery also compares while an attack is selected. Stat differences in tree tooltips must be enabled (Ctrl+D toggles them). A change in branches describes coverage and event count; it does not establish additional damage to one enemy.

For Earthshatter, Calcs also shows the Earthen Pillar limit and lifetime. Set **Active Earthen Pillars** in Configuration to calculate the quality bonus to Hit damage. The count used by the bonus is capped at the gem's pillar limit. Pillar count is separate from the number of explosions hitting an enemy: pillars that do not hit that enemy still count for the quality bonus while active. Both minimum and maximum scenarios reuse damage after this bonus, tree passives and other supports have been applied. A blank pillar count means zero; comparison notes show the count being used.

## Support gems

Under **Skills > Gem Options > Sort gems by DPS**, select **1 target: min +1** or **1 target: max model** to compare fissure supports using the same single-target scenarios shown in Calcs and tooltips. These options apply to Earthshatter and Sunder Wave. The existing Combined DPS, Hit DPS and Full DPS choices retain their usual meanings.

Support selection uses the usual **Selecting this gem will give you** comparison. **Single-target Damage** and **Single-target Hit DPS** differences appear alongside Average Damage and Hit DPS, with the same green/red values and percentage changes. Alternatives compare against the currently equipped gem. Hovering the equipped support itself shows **With this support versus without it**, so its contribution remains visible; this uses its current level and quality and preserves the socket group. Absolute scenario values remain in Calcs.

**Kaom's Madness** adds three primary fissures. Both scenario choices include those fissures together with its less Hit damage, less skill speed and less area of effect. In a one-fissure example with no other modifiers, the support changes the minimum model to two hits and the full-overlap model to four hits. Its 20% less Hit damage and 20% less skill speed make those Hit DPS results about 1.28x and 2.56x the original one-hit DPS, respectively. Actual results depend on the selected enemy, the other supports and modifiers, and the Explosion pillar cap. These are overlap scenarios, not a guarantee that every fissure hits the same enemy.

**Fist of War and Ancestral Empowerment:** the calculated Ancestral Boost now applies to each weapon's final damage, including the damage reused by the overlap scenarios. Previously the breakdown could show the multiplier while final attack damage omitted it. This uses the same fix as [upstream PR #2538](https://github.com/PathOfBuildingCommunity/PathOfBuilding-PoE2/pull/2538). The existing **Warcry calculation mode** chooses average damage or the maximum boosted hit; compare sustained DPS in average mode. The existing model for combining boost frequencies is unchanged.

- **Concussive Runes:** select its Runic Shockwave in the supported skill's active-skill list. Damage per trigger and Runic Ward cost come from the game data. Set **Successful Runic Shockwaves per second** to calculate DPS. Count only successful Heavy Stun triggers for which the Ward cost was paid; the default is zero.
- **Infernal Empowerment:** select its Combust effect and set **Empowered killing blows per second**. Ordinary hits or kills by unempowered attacks do not count. The default is zero.
- **Combustion:** enable **Combustion buff active?** while its temporary buff is active. Its added Fire damage applies to Attacks.
- **Enraged Warcry:** Calcs shows the Rage cost of bypassing a cooldown. Enable **Spend Rage to bypass cooldown?** only when enough Rage is available for each use. Otherwise the natural cooldown remains in the calculation.
- **Tireless:** the expected number of empowered uses includes the chance not to consume an empowerment. For a 25% chance, an empowerment lasts an average of `1 / 0.75` uses.
- **Daresso's Passion:** the banner's active effect shows its reduced Glory requirement.
- **Remnant supports:** Calcs shows expected remnants per spawn, pickup-range modifier, lifetime, generation chances and Runic Ward recovered per remnant. Recovery per remnant includes Remnant Potency; the additional-spawn chance does not multiply recovery from an individual pickup.
- **Verisium Manifestations:** select **Manifest Rune**, then **Verisium Projectile** or **Infernal Legion** as the minion skill. The normal minion engine calculates Life, attack damage, resistances and the life-based Ignite from Infernal Legion. Elemental Army changes the minion's resistances; Eternal Flame changes Ignite duration. Enable **Is the enemy exposed to Fire?** to apply Fire Exposure and Potent Exposure. The limit is a maximum count, not a guarantee of ten active minions; configure the actual count when using Full DPS.

Select secondary effects when comparing supports for them: **Combust** for Infernal Empowerment, **Runic Shockwave** for Concussive Runes, **On Kill** for Herald of Ash, and the active **War Banner** for its duration. Triggers with zero configured successful events per second contribute zero sustained hit and ailment DPS.

Herald of Ash retains the existing **Overkill damage** input in Configuration. Fiery Death retains PoB's existing corpse-life settings and trigger model, which assumes every eligible source hit kills; its resulting DPS depends on that assumption and does not describe an isolated surviving boss.

## Conditional passives

Urgent Call shows Life and Mana recovered per Warcry use. Made to Last contributes recovery from prevented Physical damage to the Recoup calculation, rather than treating it as Life regeneration.

Chance to Maim is shown separately from the enemy's current state. Enable **Is the enemy Maimed?** to apply Maim's debuff effects. For Crushing Blows, **Is the enemy Primed for Stun?** records the required target state; the calculation does not assume permanent Heavy Stun uptime.

## Single-target overlap scenarios

Earthshatter and Sunder's Wave also expose minimum-scenario and maximum-model Hit Damage and Hit DPS in Calcs and the common node/item/gem comparisons. Sunder's Shockwave requires other enemies to originate from and is excluded from this single-enemy model. Both reuse the selected enemy under **Configuration > Enemy Stats** (boss type, level, armour, resistances and combat conditions). There is no separate target selector.

The minimum overlap model counts one base hit plus one additional hit on the same enemy, capped by the available expected hits. For example, 50 available hits give a two-hit minimum model and a 50-hit full-overlap maximum model. If fewer than two expected hits are available, the minimum uses that smaller expected count; an unmodified one-fissure skill still counts one hit. This minimum is a chosen overlap scenario, not a guarantee that an extra fissure hits the target. Once two hits are available, adding more fissures can leave this minimum unchanged while increasing the maximum.

The maximum model assumes full overlap and computes `primary fissures * (1 + extra branching events * model hits per branch)`. It uses expected Surpassing event counts, not a maximum random roll. Explosion is capped at the gem's Earthen Pillar limit. These are separate scenario outputs; they do not alter normal Hit DPS or Full DPS, or multiply ailments.

**Extra hits per branch (model)** defaults to one. This is an explicit best-effort assumption, not a verified game mechanic: the number of children/end-pillars per branching event and same-target repeat-hit restrictions have not been established. Zero excludes branch damage. The model assumes no recursive branching. Its upper result is not a proven in-game upper bound. Explosion DPS additionally assumes that the existing attack rate can supply and detonate the modeled pillars; Warcry timing, stationary-target placement, pillar replacement and geometry are not simulated. Existing active pillars for the quality bonus remain controlled by the separate pillar-count setting.

Global Warcry recovery is visible in comparisons even with an attack selected. Crushing Blows compares its guaranteed Heavy Stun **against Primed enemies** without assuming that all enemies are always Primed.

Earthshatter's Explosion already receives PoB's generic `1 + Aftershock chance / 100` factor in Hit DPS, and the single-target DPS scenarios reuse that result once. This confirms the current calculation path, not the physical pillar activation rules: it does not simulate the timing of Aftershocks or Warcries, pillar creation/consumption, or repeated activation of the same pillar. The breakdown identifies this existing factor so that an extra activation multiplier is not silently added on top of it. Exact pillar behavior remains unverified.
