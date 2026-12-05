# What each animal is fed (Match the Food)

The Feeding game gives every animal ONE food, its staple (`mainFood` in `assets/data/wildlife.json`). `diet` lists everything else it really eats; that list only keeps the game from offering a "wrong" food that is actually fine for an animal in the round (the fruit picture is an apple-like fruit, which only the langur is fed).

| Animal | Fed in the game | Also eats (`diet`) | Evidence |
|---|---|---|---|
| Asiatic lion | Deer & antelope | | Wild prey is about 74-80% of the diet in Gir; chital and sambar lead, then nilgai and wild pig (Journal of Vertebrate Biology 72, 2023; WCS scat studies) |
| Indian leopard | Deer & antelope | small animals | Gir scats: chital about 40%, langur 25%, also boar and porcupine (Chellam 1993, cited in Indian reviews) |
| Chital | Grass | leaves, fruit, flowers | Mixed feeder in Gir: grass plus browse; fruit when grass is short |
| Sambar | Leaves | grass, fruit | Browser that grazes when green grass is there; fallen fruit, leaves, flowers (Sariska studies) |
| Nilgai | Grass | leaves | Grasses are the bulk of the diet (about 60% in a two-year study), forbs and browse the rest |
| Striped hyena | Leftovers (carrion) | small animals, fruit | Scavenger; Gir scat study: wild prey 64%, livestock 21%, plants about 10% |
| Indian peafowl | Seeds | insects, fruit | Plant matter about 91% of the diet; grass seeds and grains lead; insects, small reptiles; wild berries such as ber (Indian BIRDS 7(5)). Not apples |
| Grey langur | Fruit (the apple-like picture) | leaves, flowers | Leaves are the biggest part of the diet (about 52-61%), with fruit and flowers next, so fruit is a true but not the main food: the exhibit shows fruit by request |
| Crocodile (mugger) | Fish | small animals | Mainly fish (about 80% in one river), then birds and mammals (J. Threatened Taxa 2024) |
| Golden jackal | Small animals | leftovers, fruit, insects | Rodents, birds and reptiles; carrion and fruit (jujube) when prey is scarce (Mongabay India 2024; Gir scat study) |

Food pictures: all eight foods are the artist's watercolours (`assets/art/props/food_*.png`): deer & antelope (a deer), grass, leaves, fruit (an apple), leftovers (a bone), seeds, fish, small animals (a mouse).

Each animal's `verified` flag stays false until a forest-department reviewer signs the data off.
