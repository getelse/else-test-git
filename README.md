# Else — maquette de test du questionnaire

Page statique servie par GitHub Pages.

- `index.html` : la maquette cliquable du questionnaire (version 2).
- `supabase/else-test.sql` : les tables qui reçoivent les résultats du test, une par salve (ajout seul, aucune lecture publique).

Première salve (jusqu'au 05/12/2026) : la page envoyait des temps, des positions et des nombres de caractères, jamais les textes.

Seconde salve : la page envoie, à chaque écran, les temps, les positions et les réponses écrites validées, sans nom. C'est annoncé sur le premier écran. Un brouillon non validé ne part jamais. Les textes sont supprimés 30 jours après la fin de la salve (requête en bas de `supabase/else-test.sql`).

Test clos le 10/12/2026 : la page n'envoie plus rien (le code d'envoi est retiré) et la base refuse tout ajout. La page reste consultable comme maquette.
