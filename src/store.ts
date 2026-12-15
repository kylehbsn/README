// App-wide state: the save (persisted to localStorage on every change) plus the current mix.
import { loadSave, writeSave, newSave, type SaveData, type StrainRecord } from './engine/save';
import { applyAll, type MixEvent } from './engine/mix';
import { STARTER_BY_ID } from './data/buds';

export interface LabState {
  root: string;
  /** Traits of the bud we started from. */
  baseTraits: string[];
  baseRecipe: string[][];
  baseName: string;
  baseId: string | null;
  baseMutant: boolean;
  added: string[];
}

const LAB_KEY = 'strainlab.lab.v1';

function freshLab(root = 'plain'): LabState {
  const b = STARTER_BY_ID[root];
  return { root, baseTraits: [...b.traits], baseRecipe: [], baseName: b.name, baseId: null, baseMutant: false, added: [] };
}

function loadLab(): LabState {
  try {
    const raw = localStorage.getItem(LAB_KEY);
    if (!raw) return freshLab();
    const l = JSON.parse(raw) as LabState;
    if (!STARTER_BY_ID[l.root] || !Array.isArray(l.added) || !Array.isArray(l.baseTraits)) return freshLab();
    applyAll(l.baseTraits, l.added); // throws if anything is unknown
    return l;
  } catch {
    return freshLab();
  }
}

type Listener = () => void;
const listeners = new Set<Listener>();

export const store = {
  save: loadSave(localStorage),
  lab: loadLab(),
  persist(): void {
    try {
      writeSave(localStorage, store.save);
      localStorage.setItem(LAB_KEY, JSON.stringify(store.lab));
    } catch {
      /* storage full or blocked: the game still works this session */
    }
    listeners.forEach((fn) => fn());
  },
  subscribe(fn: Listener): () => void {
    listeners.add(fn);
    return () => listeners.delete(fn);
  },
  currentMix(): { traits: string[]; events: MixEvent[] } {
    return applyAll(store.lab.baseTraits, store.lab.added);
  },
  startFrom(root: string): void {
    store.lab = freshLab(root);
    store.persist();
  },
  useAsBase(r: StrainRecord): void {
    store.lab = { root: r.root, baseTraits: [...r.traits], baseRecipe: r.recipe.map((g) => [...g]), baseName: r.customName || r.name, baseId: r.id, baseMutant: r.mutant, added: [] };
    store.persist();
  },
  replaceSave(s: SaveData): void {
    store.save = s;
    store.persist();
  },
  reset(): void {
    store.save = newSave();
    store.lab = freshLab();
    store.persist();
  },
};
