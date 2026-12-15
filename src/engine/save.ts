// Save data: shape, defaults, (de)serialisation and unlock rules. No DOM here so it can be tested.
import { INGREDIENTS } from '../data/ingredients';
import { RARITIES, type RarityId } from '../data/rarity';
import { STARTER_BY_ID } from '../data/buds';
import { TRAIT_BY_ID } from '../data/traits';
import { SECRET_BY_ID } from '../data/secrets';
import type { StrainInfo } from './strain';

export const SAVE_KEY = 'strainlab.save.v1';
export const SAVE_VERSION = 1;

export interface StrainRecord {
  id: string;
  key: string;
  root: string;
  traits: string[];
  mutant: boolean;
  rarity: RarityId;
  score: number;
  name: string;
  customName?: string;
  /** Each generation's added ingredients, oldest first. */
  recipe: string[][];
  foundAt: number;
  fav: boolean;
  secret?: string;
  timesGrown: number;
}

export interface Settings {
  muted: boolean;
  music: boolean;
  sandbox: boolean;
  motion: 'auto' | 'reduced' | 'full';
}

export interface SaveData {
  version: number;
  strains: StrainRecord[];
  discoveredTraits: string[];
  discoveredReactions: string[];
  settings: Settings;
  stats: { grows: number; mutants: number };
  /** Ingredients the player has already been told about (for "new!" badges). */
  seenIngredients: string[];
  /** Finished or skipped the first-time tutorial. */
  tutorialDone: boolean;
  /** Ingredients unlocked through Easter eggs. */
  eggs: string[];
}

export function newSave(): SaveData {
  return {
    version: SAVE_VERSION,
    strains: [],
    discoveredTraits: [],
    discoveredReactions: [],
    settings: { muted: false, music: true, sandbox: false, motion: 'auto' },
    stats: { grows: 0, mutants: 0 },
    seenIngredients: INGREDIENTS.filter((i) => i.unlock.kind === 'start').map((i) => i.id),
    tutorialDone: false,
    eggs: [],
  };
}

const RARITY_IDS = new Set(RARITIES.map((r) => r.id));
const isStrArr = (v: unknown): v is string[] => Array.isArray(v) && v.every((x) => typeof x === 'string');

function cleanRecord(r: unknown): StrainRecord | null {
  if (!r || typeof r !== 'object') return null;
  const o = r as Record<string, unknown>;
  if (typeof o.id !== 'string' || typeof o.key !== 'string' || typeof o.root !== 'string') return null;
  if (!STARTER_BY_ID[o.root]) return null;
  if (!isStrArr(o.traits) || !o.traits.every((t) => TRAIT_BY_ID[t])) return null;
  if (typeof o.rarity !== 'string' || !RARITY_IDS.has(o.rarity as RarityId)) return null;
  if (!Array.isArray(o.recipe) || !o.recipe.every(isStrArr)) return null;
  return {
    id: o.id,
    key: o.key,
    root: o.root,
    traits: o.traits,
    mutant: o.mutant === true,
    rarity: o.rarity as RarityId,
    score: typeof o.score === 'number' ? o.score : 0,
    name: typeof o.name === 'string' ? o.name : 'Unnamed Bud',
    customName: typeof o.customName === 'string' && o.customName.trim() ? o.customName.slice(0, 40) : undefined,
    recipe: o.recipe as string[][],
    foundAt: typeof o.foundAt === 'number' ? o.foundAt : Date.now(),
    fav: o.fav === true,
    secret: typeof o.secret === 'string' && SECRET_BY_ID[o.secret] ? o.secret : undefined,
    timesGrown: typeof o.timesGrown === 'number' ? o.timesGrown : 1,
  };
}

/** Parse and validate save JSON. Throws on anything that isn't a Strain Lab save. */
export function parseSave(json: string): SaveData {
  let raw: unknown;
  try {
    raw = JSON.parse(json);
  } catch {
    throw new Error("That doesn't look like a save file.");
  }
  if (!raw || typeof raw !== 'object' || (raw as { game?: unknown }).game !== 'strain-lab') {
    // Accept bare saves too (as stored in localStorage).
    if (!raw || typeof raw !== 'object' || !Array.isArray((raw as { strains?: unknown }).strains)) {
      throw new Error("That isn't a Strain Lab save.");
    }
  }
  const o = ((raw as { data?: unknown }).data ?? raw) as Record<string, unknown>;
  if (typeof o.version === 'number' && o.version > SAVE_VERSION) throw new Error('That save is from a newer version.');
  const base = newSave();
  const strains = Array.isArray(o.strains) ? o.strains.map(cleanRecord).filter((r): r is StrainRecord => !!r) : [];
  const settings = (o.settings ?? {}) as Partial<Settings>;
  const stats = (o.stats ?? {}) as Partial<SaveData['stats']>;
  return {
    version: SAVE_VERSION,
    strains,
    discoveredTraits: isStrArr(o.discoveredTraits) ? o.discoveredTraits.filter((t) => TRAIT_BY_ID[t]) : [],
    discoveredReactions: isStrArr(o.discoveredReactions) ? o.discoveredReactions : [],
    settings: {
      muted: settings.muted === true,
      music: settings.music !== false,
      sandbox: settings.sandbox === true,
      motion: settings.motion === 'reduced' || settings.motion === 'full' ? settings.motion : 'auto',
    },
    stats: { grows: Number(stats.grows) || 0, mutants: Number(stats.mutants) || 0 },
    seenIngredients: isStrArr(o.seenIngredients) ? o.seenIngredients : base.seenIngredients,
    // Saves from before the tutorial existed: skip it for anyone who has already played.
    tutorialDone: typeof o.tutorialDone === 'boolean' ? o.tutorialDone : strains.length > 0,
    eggs: isStrArr(o.eggs) ? o.eggs.filter((id) => INGREDIENTS.some((i) => i.id === id && i.unlock.kind === 'egg')) : [],
  };
}

export function serialiseSave(save: SaveData): string {
  return JSON.stringify(save);
}

/** Wrapped form used for exported files. */
export function exportSave(save: SaveData): string {
  return JSON.stringify({ game: 'strain-lab', exportedAt: new Date().toISOString(), data: save }, null, 1);
}

export interface Storage {
  getItem(k: string): string | null;
  setItem(k: string, v: string): void;
  removeItem(k: string): void;
}

export function loadSave(storage: Storage): SaveData {
  const raw = storage.getItem(SAVE_KEY);
  if (!raw) return newSave();
  try {
    return parseSave(raw);
  } catch {
    // Keep the broken save aside rather than silently destroying it.
    storage.setItem(`${SAVE_KEY}.broken`, raw);
    return newSave();
  }
}

export function writeSave(storage: Storage, save: SaveData): void {
  storage.setItem(SAVE_KEY, serialiseSave(save));
}

// ── Unlocks ──

export function isUnlocked(save: SaveData, ingredientId: string): boolean {
  if (save.settings.sandbox) return true;
  const ing = INGREDIENTS.find((i) => i.id === ingredientId);
  if (!ing) return false;
  const u = ing.unlock;
  if (u.kind === 'start') return true;
  if (u.kind === 'strains') return save.strains.length >= u.n;
  if (u.kind === 'egg') return save.eggs.includes(ingredientId);
  return save.discoveredTraits.includes(u.trait);
}

export function unlockedIngredients(save: SaveData): string[] {
  return INGREDIENTS.filter((i) => isUnlocked(save, i.id)).map((i) => i.id);
}

export function unlockHint(ingredientId: string): string {
  const ing = INGREDIENTS.find((i) => i.id === ingredientId);
  if (!ing) return '';
  const u = ing.unlock;
  if (u.kind === 'start') return 'Unlocked';
  if (u.kind === 'strains') return `Find ${u.n} strains to unlock`;
  if (u.kind === 'egg') return 'Hidden. Somewhere in the lab, something wants holding';
  return `Discover the ${TRAIT_BY_ID[u.trait].name} trait to unlock`;
}

/** Record a grow. Returns the record and whether it was new. */
export function recordStrain(
  save: SaveData,
  info: StrainInfo,
  recipe: string[][],
  seen: { traits: string[]; reactions: string[] } = { traits: [], reactions: [] },
  now = Date.now(),
): { record: StrainRecord; isNew: boolean } {
  save.stats.grows++;
  if (info.mutant) save.stats.mutants++;
  for (const t of [...info.traits, ...seen.traits]) if (!save.discoveredTraits.includes(t)) save.discoveredTraits.push(t);
  for (const r of seen.reactions) if (!save.discoveredReactions.includes(r)) save.discoveredReactions.push(r);
  const existing = save.strains.find((s) => s.id === info.id);
  if (existing) {
    existing.timesGrown++;
    return { record: existing, isNew: false };
  }
  const record: StrainRecord = {
    id: info.id,
    key: info.key,
    root: info.root,
    traits: [...info.traits],
    mutant: info.mutant,
    rarity: info.rarity,
    score: info.score,
    name: info.name,
    recipe: recipe.map((g) => [...g]),
    foundAt: now,
    fav: false,
    secret: info.secret,
    timesGrown: 1,
  };
  save.strains.push(record);
  return { record, isNew: true };
}

export function displayName(r: StrainRecord): string {
  return r.customName || r.name;
}
