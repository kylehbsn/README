import { describe, expect, it } from 'vitest';
import { newSave, parseSave, serialiseSave, exportSave, loadSave, writeSave, recordStrain, isUnlocked, SAVE_KEY, type Storage } from '../src/engine/save';
import { applyAll } from '../src/engine/mix';
import { buildStrain } from '../src/engine/strain';

function memStorage(): Storage & { data: Map<string, string> } {
  const data = new Map<string, string>();
  return { data, getItem: (k) => data.get(k) ?? null, setItem: (k, v) => void data.set(k, v), removeItem: (k) => void data.delete(k) };
}

function sampleSave() {
  const save = newSave();
  const steps = ['gasoline', 'beans'];
  const traits = applyAll([], steps).traits;
  recordStrain(save, buildStrain('plain', traits, steps, false), [steps], { traits: ['flammable', 'gassy'], reactions: ['flammable|gassy>explosive'] }, 1700000000000);
  save.strains[0].fav = true;
  save.strains[0].customName = 'Big Bang Theory';
  save.settings.muted = true;
  save.settings.music = false;
  return save;
}

describe('saving and loading', () => {
  it('round-trips through localStorage', () => {
    const storage = memStorage();
    const save = sampleSave();
    writeSave(storage, save);
    expect(loadSave(storage)).toEqual(save);
  });

  it('round-trips through export/import', () => {
    const save = sampleSave();
    expect(parseSave(exportSave(save))).toEqual(save);
    expect(parseSave(serialiseSave(save))).toEqual(save);
  });

  it('starts fresh when nothing is saved', () => {
    expect(loadSave(memStorage())).toEqual(newSave());
  });

  it('keeps a corrupt save aside instead of crashing', () => {
    const storage = memStorage();
    storage.setItem(SAVE_KEY, '{not json');
    expect(loadSave(storage)).toEqual(newSave());
    expect(storage.getItem(`${SAVE_KEY}.broken`)).toBe('{not json');
  });

  it('rejects files that are not Strain Lab saves', () => {
    expect(() => parseSave('hello')).toThrow();
    expect(() => parseSave('{"foo":1}')).toThrow();
    expect(() => parseSave(JSON.stringify({ game: 'strain-lab', data: { version: 99, strains: [] } }))).toThrow();
  });

  it('drops invalid strain records but keeps valid ones', () => {
    const save = sampleSave();
    const raw = JSON.parse(serialiseSave(save));
    raw.strains.push({ id: 'x', key: 'x', root: 'nope', traits: [], rarity: 'common', recipe: [] });
    raw.strains.push({ id: 'y', key: 'y', root: 'plain', traits: ['not-a-trait'], rarity: 'common', recipe: [] });
    expect(parseSave(JSON.stringify(raw)).strains.length).toBe(1);
  });

  it('records discoveries and counts repeat grows without duplicating', () => {
    const save = sampleSave();
    expect(save.discoveredTraits).toEqual(expect.arrayContaining(['explosive', 'flammable', 'gassy']));
    const traits = applyAll([], ['gasoline', 'beans']).traits;
    const again = recordStrain(save, buildStrain('plain', traits, ['beans', 'gasoline'], false), [['beans', 'gasoline']]);
    expect(again.isNew).toBe(false);
    expect(save.strains.length).toBe(1);
    expect(save.strains[0].timesGrown).toBe(2);
  });

  it('unlocks ingredients from discoveries, and sandbox unlocks everything', () => {
    const save = newSave();
    expect(isUnlocked(save, 'garlic')).toBe(false);
    save.discoveredTraits.push('explosive');
    expect(isUnlocked(save, 'garlic')).toBe(true);
    expect(isUnlocked(save, 'black_hole')).toBe(false);
    save.settings.sandbox = true;
    expect(isUnlocked(save, 'black_hole')).toBe(true);
  });

  it('shows the tutorial to new players but not to people with older saves who have already played', () => {
    expect(newSave().tutorialDone).toBe(false);
    const old = JSON.parse(serialiseSave(sampleSave()));
    delete old.tutorialDone;
    expect(parseSave(JSON.stringify(old)).tutorialDone).toBe(true);
    const empty = JSON.parse(serialiseSave(newSave()));
    delete empty.tutorialDone;
    expect(parseSave(JSON.stringify(empty)).tutorialDone).toBe(false);
  });

  it('turns music on for saves made before music existed', () => {
    const old = JSON.parse(serialiseSave(newSave()));
    delete old.settings.music;
    expect(parseSave(JSON.stringify(old)).settings.music).toBe(true);
  });

  it('unlocks the Easter egg ingredient only once found, and keeps it through a save', () => {
    const save = newSave();
    expect(isUnlocked(save, 'brown_envelope')).toBe(false);
    save.eggs.push('brown_envelope');
    expect(isUnlocked(save, 'brown_envelope')).toBe(true);
    const back = parseSave(serialiseSave(save));
    expect(back.eggs).toEqual(['brown_envelope']);
    const junk = JSON.parse(serialiseSave(save));
    junk.eggs = ['gasoline', 'nope'];
    expect(parseSave(JSON.stringify(junk)).eggs).toEqual([]);
  });
});
