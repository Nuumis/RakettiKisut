extends RefCounted
## The riddles of the owl Huhu: [the question, [picture, what it is called] of the right one, and of two others].

const ALL := [
	["Keltainen ja kaareva, apinan herkku. Mikä se on?", ["banana", "Banaani"], ["carrot", "Porkkana"], ["egg", "Muna"]],
	["Minulla on kuori mutta ei kantta. Sisällä asuu keltainen aurinko.", ["egg", "Muna"], ["apple", "Omena"], ["bread", "Leipä"]],
	["Pieni ja sininen. Maalaan kielesi, jos syöt minut.", ["blueberry", "Mustikka"], ["candy", "Karkki"], ["egg", "Muna"]],
	["Kasvan maan alla, ja vihreä tukkani heiluu tuulessa. Pupu tuntee minut.", ["carrot", "Porkkana"], ["apple", "Omena"], ["chanterelle", "Kantarelli"]],
	["Minulla on yksi jalka ja keltainen hattu, mutta en osaa kävellä.", ["chanterelle", "Kantarelli"], ["boots_yellow", "Keltaiset saappaat"], ["banana", "Banaani"]],
	["Uin koko päivän, enkä koskaan tarvitse pyyhettä.", ["fish", "Kala"], ["boots_red", "Saappaat"], ["bread", "Leipä"]],
	["Meitä on aina kaksi. Rakastamme lätäköitä.", ["boots_red", "Saappaat"], ["fish", "Kala"], ["book", "Kirja"]],
	["Minulla on selkä mutta ei jalkoja, ja paljon lehtiä mutta ei oksia.", ["book", "Kirja"], ["furn_chair", "Tuoli"], ["furn_plant", "Kukka"]],
	["Minulla on neljä jalkaa, mutta en juokse koskaan. Istu syliini!", ["furn_chair", "Tuoli"], ["furn_teddy", "Nalle"], ["furn_rug", "Matto"]],
	["Tanssin narun päässä ja karkaan taivaalle, jos päästät irti.", ["balloon_red", "Ilmapallo"], ["apple", "Omena"], ["furn_lamp", "Lamppu"]],
	["Kun nukahdan, tulee pimeää. Kun herään, voit taas lukea.", ["furn_lamp", "Lamppu"], ["furn_chair", "Tuoli"], ["glasses_round", "Silmälasit"]],
	["Istun nenällä ja pidän kiinni korvista.", ["glasses_round", "Silmälasit"], ["scarf_red", "Huivi"], ["hat_beanie", "Pipo"]],
	["Halaan kaulaasi, kun on kylmä.", ["scarf_red", "Huivi"], ["glasses_round", "Silmälasit"], ["boots_red", "Saappaat"]],
	["Olen lämmin ja pullea, ja tuoksun koko kylään.", ["bun", "Pulla"], ["fish", "Kala"], ["balloon_red", "Ilmapallo"]],
	["Mehiläiset tekevät minua koko kesän.", ["honey", "Hunaja"], ["milk", "Maito"], ["blueberry", "Mustikka"]],
	["Valkoista, ja tulee lehmältä. Kissat pitävät minusta.", ["milk", "Maito"], ["honey", "Hunaja"], ["snow_cannon", "Lumitykki"]],
	["Punainen ja pyöreä. Putoan puusta, kun olen valmis.", ["apple", "Omena"], ["balloon_red", "Ilmapallo"], ["strawberry", "Mansikka"]],
	["Pukuni on punainen, ja siinä on sata pientä siementä.", ["strawberry", "Mansikka"], ["apple", "Omena"], ["carrot", "Porkkana"]],
	["Minulla on kahdet sakset, mutta en leikkaa paperia. Uin takaperin.", ["crayfish", "Rapu"], ["fish", "Kala"], ["furn_teddy", "Nalle"]],
	["Nukun vieressäsi enkä koskaan puhu, mutta tiedän kaikki salaisuutesi.", ["furn_teddy", "Nalle"], ["furn_lamp", "Lamppu"], ["book", "Kirja"]],
	["Minulla on pitkä siima ja paljon aikaa. Odotan, että joku nykäisee.", ["rod", "Onki"], ["scarf_red", "Huivi"], ["magic_yarn", "Lankakerä"]],
	["Olen pyöreä ja pitkä yhtä aikaa. Kissa jahtaa minua lattialla.", ["magic_yarn", "Lankakerä"], ["apple", "Omena"], ["furn_rug", "Matto"]],
	["Kukun joka tunti, mutta en ole oikea lintu.", ["furn_cuckoo", "Käkikello"], ["furn_teddy", "Nalle"], ["furn_lamp", "Lamppu"]],
	["Olen keltainen ja uin kylvyssä. Jos painat minua, minä vinkaisen.", ["find_duck", "Kylpyankka"], ["egg", "Muna"], ["fish", "Kala"]],
	["Olen kotoisin mereltä. Pane minut korvallesi, niin kuulet aallot.", ["find_shell", "Simpukka"], ["book", "Kirja"], ["cookie", "Keksi"]]]
