// Kommentar vor dem Meta
export const meta = {
  name: 'demo-lauf', // Name
  description: "Demo-Lauf mit drei Phasen, 'Anfuehrung' und \"Escape\"",
  /* Blockkommentar */
  phases: [
    { title: 'Sichten', detail: 'lesen', },
    { title: 'Bauen' },
    { title: `Review`, },
  ],
  zahl: 3, an: true, nix: null,
}
phase('Sichten')
const x = { nicht: 'ausfuehren' }
