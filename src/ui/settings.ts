// Settings: sound, sandbox, motion, export/import, reset, how to play.
import { music } from '../music';
import { store } from '../store';
import { exportSave, parseSave } from '../engine/save';
import { sfx } from '../audio';
import { applyMotionClass, confirmDialog, openSheet, toast } from './dom';
import { startTutorial } from './tutorial';

export function openSettings(onChange: () => void): void {
  const st = store.save.settings;
  const s = openSheet(
    'Settings',
    `<div class="settings">
      <label class="switch-row"><span><b>Sound</b><small>Bleeps, splats and fanfares</small></span><input type="checkbox" role="switch" data-s="sound" ${st.muted ? '' : 'checked'}></label>
      <label class="switch-row"><span><b>Music</b><small>A mellow late-night loop</small></span><input type="checkbox" role="switch" data-s="music" ${st.music ? 'checked' : ''}></label>
      <label class="switch-row"><span><b>Sandbox mode</b><small>Unlock every ingredient. Discoveries still count.</small></span><input type="checkbox" role="switch" data-s="sandbox" ${st.sandbox ? 'checked' : ''}></label>
      <label class="switch-row"><span><b>Motion</b><small>"Auto" follows your device's reduced-motion setting</small></span>
        <select data-s="motion" aria-label="Motion"><option value="auto">Auto</option><option value="reduced">Reduced</option><option value="full">Full</option></select></label>
      <h3 class="sub">Your save</h3>
      <p class="muted small">Saved automatically on this device. Export a copy to move it or keep it safe.</p>
      <div class="row-btns wrap">
        <button class="btn" data-s="export">Export save</button>
        <button class="btn" data-s="copy">Copy save code</button>
        <label class="btn file-btn">Import file<input type="file" accept="application/json,.json,.txt" data-s="import" hidden></label>
      </div>
      <details class="paste"><summary>Paste a save code</summary>
        <textarea rows="4" data-s="paste-text" aria-label="Save code" placeholder="Paste your save code here"></textarea>
        <button class="btn small" data-s="paste">Load pasted save</button>
      </details>
      <h3 class="sub">Danger zone</h3>
      <button class="btn btn-danger" data-s="reset">Reset everything</button>
      <h3 class="sub">How to play</h3>
      <button class="btn" data-s="tutorial">Replay the tutorial</button>
      <ol class="howto">
        <li>Pick a starting bud.</li>
        <li>Chuck in up to 4 ingredients. Each adds a trait. Bong water washes the last one off.</li>
        <li>Some traits fuse into stronger ones. Fusions can chain.</li>
        <li>Press <b>Grow it</b>. Your strain goes in the Catalogue.</li>
        <li>Use any strain as a new base to keep building. A bud holds 6 traits; when full, the weakest drops off.</li>
      </ol>
      <p class="muted small">Strain Lab is pure cartoon fantasy. Nothing here is real growing, mixing or dosing advice, and please don't put petrol on plants.</p>
    </div>`,
  );
  (s.body.querySelector('[data-s="motion"]') as HTMLSelectElement).value = st.motion;
  s.body.addEventListener('change', async (e) => {
    const t = e.target as HTMLInputElement;
    const k = t.dataset.s;
    if (k === 'sound') {
      st.muted = !t.checked;
      store.persist();
      sfx.click();
      music.sync();
    } else if (k === 'music') {
      st.music = t.checked;
      store.persist();
      music.sync();
    } else if (k === 'sandbox') {
      st.sandbox = t.checked;
      store.persist();
      toast(t.checked ? 'Sandbox on: everything unlocked.' : 'Sandbox off.', 'good');
    } else if (k === 'motion') {
      st.motion = (t as unknown as HTMLSelectElement).value as typeof st.motion;
      store.persist();
      applyMotionClass();
    } else if (k === 'import' && t.files?.[0]) {
      await importText(await t.files[0].text());
      t.value = '';
    }
    onChange();
  });
  s.body.addEventListener('click', async (e) => {
    const b = (e.target as HTMLElement).closest('[data-s]') as HTMLElement | null;
    if (!b) return;
    const k = b.dataset.s;
    if (k === 'export') {
      const blob = new Blob([exportSave(store.save)], { type: 'application/json' });
      const a = document.createElement('a');
      a.href = URL.createObjectURL(blob);
      a.download = `strain-lab-save-${new Date().toISOString().slice(0, 10)}.json`;
      a.click();
      setTimeout(() => URL.revokeObjectURL(a.href), 1000);
      toast('Save exported.', 'good');
    } else if (k === 'copy') {
      try {
        await navigator.clipboard.writeText(exportSave(store.save));
        toast('Save code copied.', 'good');
      } catch {
        toast("Couldn't copy. Try Export instead.", 'warn');
      }
    } else if (k === 'paste') {
      await importText((s.body.querySelector('[data-s="paste-text"]') as HTMLTextAreaElement).value);
    } else if (k === 'tutorial') {
      s.close();
      setTimeout(startTutorial, 250);
    } else if (k === 'reset') {
      const ok = await confirmDialog('Reset everything?', 'This deletes every strain, discovery and setting on this device. It cannot be undone. Maybe export first?', 'Yes, reset it all');
      if (!ok) return;
      store.reset();
      applyMotionClass();
      s.close();
      toast('All reset. Fresh pots for everyone.', 'good');
      onChange();
    }
  });

  async function importText(text: string): Promise<void> {
    try {
      const data = parseSave(text.trim());
      const ok = await confirmDialog('Load this save?', `It has <b>${data.strains.length}</b> strains. Your current save will be replaced.`, 'Load it');
      if (!ok) return;
      store.replaceSave(data);
      applyMotionClass();
      s.close();
      toast('Save loaded.', 'good');
      onChange();
    } catch (err) {
      toast((err as Error).message, 'warn', 3500);
    }
  }
}
