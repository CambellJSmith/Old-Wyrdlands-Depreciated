# Royal city housing

A king whose player affection reaches **150** grants permanent permission to buy
one home in his own city for **10,000 coins**. A small child observer records the
permission when affection crosses the threshold, including restored affection.
Once earned, permission remains even if affection later falls.

The king's native dialogue offers “May I Buy A House In The City?” Below the
threshold he asks for greater trust. With permission he presents the exact price
and explicit confirmation/refusal buttons. Purchase validates the current city,
king, permission, ownership and funds before transferring physical coins to the
king and recording permanent ownership. Repeated/stale acceptance cannot charge
twice. The existing king's save record owns both flags; older saves need no new
mandatory fields.

`CityHousing` builds one deterministic vacant timber-framed home beside the castle
at city-local `(36, -60)` without consuming the city's existing random stream.
Cities now contain 53 houses and their original 52 residents. Existing homes,
merchants, residents and household assignments are unchanged. The additional plot
has no resident, retains street/patrol clearance and uses ordinary house generation,
furnishings, collision and interior save identity. Its sign changes from For Sale
to Your Home when purchased. Entry is blocked before purchase. Every city's house
is owned independently, and all ordinary container reset rules still apply.

Run after importing with Godot 4.7:

```sh
godot --headless --path . --script world/settlements/housing/tests/check_city_housing.gd
godot --headless --path . --script world/settlements/tests/check_city.gd
godot --headless --path . --script actors/npcs/households/tests/check_household_ownership.gd
```

The purchase integration covers the exact threshold, enduring permission, missing
funds, native confirmation and refusal, exact transfers, duplicate protection,
locked/unlocked entry, furnished interior, disk ownership, stable reconstruction
and isolation between cities. The city checks retain population, merchant, patrol,
interior travel and save/load coverage.
