import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { after, afterEach, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  doc,
  getDocs,
  serverTimestamp,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

const projectId = 'demo-h2go-rules-test';
const stationId = 'station-1';
const customerId = 'customer-1';
const ownerId = 'owner-1';
const riderId = 'rider-1';

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: await readFile(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

after(async () => {
  await testEnv.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, `stations/${stationId}`), {
      ownerId,
      status: 'active',
      deliveryFee: 10,
      riderLimit: 5,
    });
    await setDoc(doc(db, `users/${customerId}`), {
      role: 'customer',
      stationId,
      name: 'Customer',
    });
    await setDoc(doc(db, `users/${ownerId}`), {
      role: 'owner',
      stationId,
      name: 'Owner',
    });
    await setDoc(doc(db, `users/${riderId}`), {
      role: 'rider',
      stationId,
      name: 'Rider',
    });
  });
});

afterEach(async () => {
  await testEnv.clearFirestore();
});

function dbFor(uid) {
  return testEnv.authenticatedContext(uid).firestore();
}

function orderData(overrides = {}) {
  return {
    stationId,
    customerId,
    customerName: 'Customer',
    phone: '555-0100',
    address: '1 Main Street',
    landmark: '',
    items: [{ productId: 'water-1', name: 'Water', price: 60, qty: 1 }],
    subtotal: 60,
    deliveryFee: 10,
    total: 70,
    paymentName: 'Cash',
    paymentKind: 'on_delivery',
    paymentStatus: 'unpaid',
    referenceNo: '',
    receiptUrl: '',
    note: '',
    status: 'pending',
    createdAt: serverTimestamp(),
    statusTimes: { pending: serverTimestamp() },
    ...overrides,
  };
}

test('customer order and order counter must be created together', async () => {
  const db = dbFor(customerId);
  const orderId = 'order-valid';
  const batch = writeBatch(db);
  batch.set(
    doc(db, `stations/${stationId}/orders/${orderId}`),
    orderData(),
  );
  batch.set(doc(db, `stations/${stationId}/counters/orders`), {
    count: 1,
    lastOrderId: orderId,
  });

  await assertSucceeds(batch.commit());
});

test('customer order counter can retain the subscription cycle start field', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), `stations/${stationId}/counters/orders`),
      { count: 3, cycleStart: new Date() },
    );
  });

  const db = dbFor(customerId);
  const orderId = 'order-with-cycle-start';
  const batch = writeBatch(db);
  batch.set(
    doc(db, `stations/${stationId}/orders/${orderId}`),
    orderData(),
  );
  batch.set(
    doc(db, `stations/${stationId}/counters/orders`),
    { count: 4, lastOrderId: orderId },
    { merge: true },
  );

  await assertSucceeds(batch.commit());
});

test('customer cannot assign an arbitrary rider when creating an order', async () => {
  const db = dbFor(customerId);
  const orderId = 'order-spoofed-rider';
  const batch = writeBatch(db);
  batch.set(
    doc(db, `stations/${stationId}/orders/${orderId}`),
    orderData({ riderId: 'attacker-uid' }),
  );
  batch.set(doc(db, `stations/${stationId}/counters/orders`), {
    count: 1,
    lastOrderId: orderId,
  });

  await assertFails(batch.commit());
});

test('station owner can create a rider invite and reserve capacity atomically', async () => {
  const db = dbFor(ownerId);
  const code = 'RIDER-TEST01';
  const batch = writeBatch(db);
  batch.set(doc(db, `riderCodes/${code}`), {
    stationId,
    used: false,
    usedBy: '',
    riderName: '',
    createdAt: serverTimestamp(),
  });
  batch.set(doc(db, `stations/${stationId}/counters/riders`), {
    joinedRiders: 0,
    pendingInvites: 1,
    lastCode: code,
  });

  await assertSucceeds(batch.commit());
});

test('rider invite redemption must pair the code, user, and counter updates', async () => {
  const code = 'RIDER-TEST02';
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, `riderCodes/${code}`), {
      stationId,
      used: false,
      usedBy: '',
      riderName: '',
    });
    await setDoc(doc(db, `stations/${stationId}/counters/riders`), {
      joinedRiders: 0,
      pendingInvites: 1,
      lastCode: code,
    });
  });

  const db = dbFor('new-rider');
  const batch = writeBatch(db);
  batch.update(doc(db, `riderCodes/${code}`), {
    used: true,
    usedBy: 'new-rider',
    riderName: 'New Rider',
  });
  batch.set(doc(db, `users/new-rider`), {
    role: 'rider',
    stationId,
    name: 'New Rider',
    email: 'rider@example.com',
    riderInviteCode: code,
    createdAt: serverTimestamp(),
  });
  batch.update(doc(db, `stations/${stationId}/counters/riders`), {
    joinedRiders: 1,
    pendingInvites: 0,
    lastCode: code,
  });

  await assertSucceeds(batch.commit());
});

test('station owner cancellation requires a non-empty reason', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), `stations/${stationId}/orders/order-cancel`),
      orderData(),
    );
  });

  const db = dbFor(ownerId);
  const orderRef = doc(db, `stations/${stationId}/orders/order-cancel`);
  await assertFails(
    updateDoc(orderRef, {
      status: 'cancelled',
      'statusTimes.cancelled': serverTimestamp(),
      cancelReason: '   ',
    }),
  );
  await assertSucceeds(
    updateDoc(orderRef, {
      status: 'cancelled',
      'statusTimes.cancelled': serverTimestamp(),
      cancelReason: 'Station temporarily closed',
    }),
  );
});

test('assigned rider can complete COD delivery and record payment', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), `stations/${stationId}/orders/order-cod`),
      orderData({ status: 'out_for_delivery', riderId }),
    );
  });

  await assertSucceeds(
    updateDoc(doc(dbFor(riderId), `stations/${stationId}/orders/order-cod`), {
      status: 'delivered',
      'statusTimes.delivered': serverTimestamp(),
      paymentStatus: 'paid',
      paidAt: serverTimestamp(),
    }),
  );
});

test('rider cannot mark online payment as collected cash', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), `stations/${stationId}/orders/order-online`),
      orderData({
        status: 'out_for_delivery',
        riderId,
        paymentKind: 'online',
        paymentStatus: 'for_verification',
      }),
    );
  });

  await assertFails(
    updateDoc(
      doc(dbFor(riderId), `stations/${stationId}/orders/order-online`),
      {
        status: 'delivered',
        'statusTimes.delivered': serverTimestamp(),
        paymentStatus: 'paid',
        paidAt: serverTimestamp(),
      },
    ),
  );
});

test('rider cannot read another station rider invite list', async () => {
  const db = dbFor(riderId);
  await assertFails(getDocs(collection(db, 'riderCodes')));
});
