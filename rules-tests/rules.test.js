// Runs against the Firestore emulator: npm run test:emulator
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc, writeBatch, increment } from 'firebase/firestore';

let env;
const as = (uid) => env.authenticatedContext(uid).firestore();
const post = {
  authorId: 'amal', nickname: 'Calm Otter', topic: 'Gratitude', text: 'A good morning',
  createdAt: new Date(), hugs: 0, reports: 0, hidden: false,
};

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-vibes-nest',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'posts/p1'), post));
});
after(() => env?.cleanup());

test('a mood is private to its owner', async () => {
  await assertSucceeds(setDoc(doc(as('amal'), 'users/amal/moods/m1'), { mood: 2, createdAt: new Date() }));
  await assertSucceeds(getDoc(doc(as('amal'), 'users/amal/moods/m1')));
  await assertFails(getDoc(doc(as('nimal'), 'users/amal/moods/m1')));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'users/amal/moods/m1')));
});

test('a mood outside the scale is refused', async () => {
  await assertFails(setDoc(doc(as('amal'), 'users/amal/moods/m2'), { mood: 9, createdAt: new Date() }));
});

test('a hug counts once and needs its marker', async () => {
  const db = as('nimal');
  await assertFails(updateDoc(doc(db, 'posts/p1'), { hugs: increment(1) }));
  const hug = () => {
    const batch = writeBatch(db);
    batch.set(doc(db, 'users/nimal/hugged/p1'), { createdAt: new Date() });
    batch.update(doc(db, 'posts/p1'), { hugs: increment(1) });
    return batch.commit();
  };
  await assertSucceeds(hug());
  await assertFails(hug());
});

test('nobody can edit the words of another person', async () => {
  await assertFails(updateDoc(doc(as('nimal'), 'posts/p1'), { text: 'changed' }));
});

test('unlisted collections are closed', async () => {
  await assertFails(setDoc(doc(as('amal'), 'anything/x'), { a: 1 }));
});
