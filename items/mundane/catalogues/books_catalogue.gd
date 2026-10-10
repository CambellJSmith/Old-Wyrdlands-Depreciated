extends RefCounted # Keep authored books metadata separate from runtime loot generation.
class_name FantasyBookCatalogue # Supply one focused family of fantasy inventory goods.

const CATEGORY: int = InventoryCategory.Type.BOOKS # Reuse the stable inventory tab classification.
const MAXIMUM_QUANTITY: int = 1 # Bound the quantity contributed by one random loot roll.
const ROWS: Array[Array] = [ # Store stable identity, title, weight, description and relative loot frequency.
    ["farmers_almanac", "Farmers Almanac", 0.35, "A stained booklet listing planting seasons and expected weather.", 4], # Describe one authored inventory item for this family.
    ["cooks_recipe_book", "Cooks Recipe Book", 0.4, "Grease marked pages describe soups, pies and preserved fruit.", 4], # Describe one authored inventory item for this family.
    ["herbalists_field_notes", "Herbalists Field Notes", 0.3, "Sketches of local herbs fill the margins of a small notebook.", 4], # Describe one authored inventory item for this family.
    ["miners_ledger", "Miners Ledger", 0.4, "Columns record ore weights, wages and borrowed tools.", 4], # Describe one authored inventory item for this family.
    ["merchant_account_book", "Merchant Account Book", 0.45, "A tightly ruled ledger full of payments and disputed debts.", 4], # Describe one authored inventory item for this family.
    ["travellers_journal", "Travellers Journal", 0.35, "A worn journal records muddy roads and disappointing inns.", 4], # Describe one authored inventory item for this family.
    ["book_of_hearth_tales", "Book Of Hearth Tales", 0.5, "A collection of village stories meant for long winter evenings.", 4], # Describe one authored inventory item for this family.
    ["songs_of_the_river", "Songs Of The River", 0.3, "A slim book of songs sung by boat crews and riverside families.", 4], # Describe one authored inventory item for this family.
    ["ballads_of_lost_kings", "Ballads Of Lost Kings", 0.45, "Old royal tragedies are arranged as verses for public recitation.", 4], # Describe one authored inventory item for this family.
    ["a_history_of_old_roads", "A History Of Old Roads", 0.55, "A patient scholar traces the routes of earlier kingdoms.", 4], # Describe one authored inventory item for this family.
    ["guide_to_common_mushrooms", "Guide To Common Mushrooms", 0.35, "Careful sketches compare edible mushrooms with their dangerous neighbours.", 4], # Describe one authored inventory item for this family.
    ["beekeepers_handbook", "Beekeepers Handbook", 0.3, "Practical notes discuss hives, swarms and harvesting honey.", 4], # Describe one authored inventory item for this family.
    ["shepherds_pocket_guide", "Shepherds Pocket Guide", 0.25, "A small book records sheep breeds and seasonal pasture advice.", 4], # Describe one authored inventory item for this family.
    ["the_patient_blacksmith", "The Patient Blacksmith", 0.45, "A practical manual describes forge care and ordinary ironwork.", 4], # Describe one authored inventory item for this family.
    ["notes_on_leatherwork", "Notes On Leatherwork", 0.35, "Diagrams show stitching patterns for boots, belts and packs.", 4], # Describe one authored inventory item for this family.
    ["surveyors_notebook", "Surveyors Notebook", 0.3, "Measurements and rough diagrams fill most of the pages.", 4], # Describe one authored inventory item for this family.
    ["temple_hymnal", "Temple Hymnal", 0.4, "A cloth bound collection of hymns with a pressed flower inside.", 4], # Describe one authored inventory item for this family.
    ["pilgrims_roadbook", "Pilgrims Roadbook", 0.3, "Shrines and dependable shelters are listed along an old pilgrimage route.", 4], # Describe one authored inventory item for this family.
    ["childrens_bestiary", "Childrens Bestiary", 0.35, "Bright drawings introduce familiar creatures alongside implausible monsters.", 4], # Describe one authored inventory item for this family.
    ["cave_cartographers_notes", "Cave Cartographers Notes", 0.3, "Rough cavern sketches are annotated with distances and lantern marks.", 4], # Describe one authored inventory item for this family.
    ["field_guide_to_orc_customs", "Field Guide To Orc Customs", 0.45, "An observant traveller describes clan greetings and shared meals.", 4], # Describe one authored inventory item for this family.
    ["elven_poetry_primer", "Elven Poetry Primer", 0.35, "Short poems appear beside careful pronunciation notes.", 2], # Describe one authored inventory item for this family.
    ["dwarven_masonry_manual", "Dwarven Masonry Manual", 0.6, "Dense diagrams explain arches, dressed stone and underground supports.", 2], # Describe one authored inventory item for this family.
    ["the_marsh_witch_fable", "The Marsh Witch Fable", 0.3, "A well loved story follows an apprentice through a misty wetland.", 4], # Describe one authored inventory item for this family.
    ["the_knight_and_the_turnip", "The Knight And The Turnip", 0.25, "A comic chapbook concerns a knight, a prize vegetable and a stubborn mule.", 4], # Describe one authored inventory item for this family.
    ["tales_from_the_last_ferry", "Tales From The Last Ferry", 0.35, "Boatmen recount strange passengers seen after sunset.", 4], # Describe one authored inventory item for this family.
    ["weather_signs_and_sailors", "Weather Signs And Sailors", 0.3, "Cloud shapes and coastal sayings share the same dog eared pages.", 4], # Describe one authored inventory item for this family.
    ["constellations_of_winter", "Constellations Of Winter", 0.4, "Small star charts accompany stories about the cold season sky.", 2], # Describe one authored inventory item for this family.
    ["an_unfinished_spellbook", "An Unfinished Spellbook", 0.65, "Incomplete diagrams and crossed out notes reveal a frustrated student.", 1], # Describe one authored inventory item for this family.
    ["a_treatise_on_dragons", "A Treatise On Dragons", 0.7, "A heavy scholarly work compares contradictory accounts of dragons.", 1], # Describe one authored inventory item for this family.
    ["the_empty_throne_chronicle", "The Empty Throne Chronicle", 0.55, "A faded history follows rival claimants to a long abandoned throne.", 2], # Describe one authored inventory item for this family.
    ["a_pocket_atlas", "A Pocket Atlas", 0.3, "Small maps show old borders and settlements that may have changed.", 2], # Describe one authored inventory item for this family.
] # Complete the reusable authored family without allocating scene resources.
