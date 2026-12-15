// Starter buds. Every strain traces back to one of these ("root"), which sets its base colours.
export interface StarterBud {
  id: string;
  name: string;
  traits: string[];
  /** Leaf colour, darker shade, pistil-hair colour. */
  palette: { leaf: string; dark: string; hair: string };
  blurb: string;
}

export const STARTER_BUDS: StarterBud[] = [
  { id: 'plain', name: 'Plain Jane', traits: [], palette: { leaf: '#6cc24a', dark: '#2f6b2a', hair: '#ff9a3c' }, blurb: 'A blank canvas. Beige, emotionally.' },
  { id: 'mellow', name: 'Mellow Fellow', traits: ['mellow'], palette: { leaf: '#a8d65a', dark: '#4f7a22', hair: '#ffcf5c' }, blurb: 'Laid back to the point of horizontal.' },
  { id: 'giggle', name: 'Giggle Weed', traits: ['giggly'], palette: { leaf: '#5fd18b', dark: '#1f6e45', hair: '#ff6fb0' }, blurb: 'Laughs at its own pot.' },
  { id: 'sleepy', name: 'Sleepy Steve', traits: ['sleepy'], palette: { leaf: '#4fa392', dark: '#1d5248', hair: '#c9a3ff' }, blurb: 'Steve is resting his eyes.' },
];

export const STARTER_BY_ID: Record<string, StarterBud> = Object.fromEntries(STARTER_BUDS.map((b) => [b.id, b]));
