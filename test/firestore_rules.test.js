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
  deleteDoc,
  doc,
  getDoc,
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

// ---- products: each station owner manages only their own station ----

const otherStationId = 'station-2';
const otherOwnerId = 'owner-2';

async function seedOtherStationOwner() {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, `stations/${otherStationId}`), {
      ownerId: otherOwnerId,
      status: 'active',
    });
    await setDoc(doc(db, `users/${otherOwnerId}`), {
      role: 'owner',
      stationId: otherStationId,
      name: 'Other owner',
    });
  });
}

async function seedProduct() {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), `stations/${stationId}/products/product-1`),
      { name: 'Water', capacity: '5 gallon', price: 35, isAvailable: true },
    );
  });
}

test('station owner can add, update and delete their own products', async () => {
  const db = dbFor(ownerId);
  const product = doc(db, `stations/${stationId}/products/product-1`);
  await assertSucceeds(
    setDoc(product, { name: 'Water', capacity: '5 gallon', price: 35 }),
  );
  await assertSucceeds(updateDoc(product, { price: 40 }));
  await assertSucceeds(deleteDoc(product));
});

test('customer cannot change or delete a product', async () => {
  await seedProduct();
  const product = doc(dbFor(customerId), `stations/${stationId}/products/product-1`);
  await assertFails(updateDoc(product, { price: 1 }));
  await assertFails(deleteDoc(product));
});

test('another station owner cannot change or delete these products', async () => {
  await seedProduct();
  await seedOtherStationOwner();
  const product = doc(dbFor(otherOwnerId), `stations/${stationId}/products/product-1`);
  await assertFails(updateDoc(product, { price: 1 }));
  await assertFails(deleteDoc(product));
});

// ---- rider cash and ratings ----

async function seedDeliveredCashOrder(overrides = {}) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), `stations/${stationId}/orders/order-cash`),
      orderData({
        status: 'delivered',
        riderId,
        paymentKind: 'on_delivery',
        paymentStatus: 'paid',
        ...overrides,
      }),
    );
  });
}

test('station owner can mark rider cash as received once', async () => {
  await seedDeliveredCashOrder();
  const order = doc(dbFor(ownerId), `stations/${stationId}/orders/order-cash`);
  await assertSucceeds(updateDoc(order, { remittedAt: serverTimestamp() }));
  await assertFails(updateDoc(order, { remittedAt: serverTimestamp() }));
});

test('rider cannot mark their own cash as received', async () => {
  await seedDeliveredCashOrder();
  await assertFails(
    updateDoc(
      doc(dbFor(riderId), `stations/${stationId}/orders/order-cash`),
      { remittedAt: serverTimestamp() },
    ),
  );
});

test('rider can read ratings only for their own deliveries', async () => {
  await seedDeliveredCashOrder();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(
        context.firestore(),
        `stations/${stationId}/orders/order-cash/feedback/${customerId}`,
      ),
      { rating: 5, comment: 'Fast', createdAt: serverTimestamp() },
    );
  });
  const path = `stations/${stationId}/orders/order-cash/feedback/${customerId}`;
  await assertSucceeds(getDoc(doc(dbFor(riderId), path)));

  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'users/rider-2'), {
      role: 'rider',
      stationId,
      name: 'Other rider',
    });
  });
  await assertFails(getDoc(doc(dbFor('rider-2'), path)));
});

test('station owner cannot start or complete a delivery', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), `stations/${stationId}/orders/order-assigned`),
      orderData({ status: 'rider_assigned', riderId }),
    );
  });
  const order = doc(dbFor(ownerId), `stations/${stationId}/orders/order-assigned`);
  await assertFails(
    updateDoc(order, {
      status: 'out_for_delivery',
      'statusTimes.out_for_delivery': serverTimestamp(),
    }),
  );
});

test('assigned rider can start their delivery', async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), `stations/${stationId}/orders/order-assigned`),
      orderData({ status: 'rider_assigned', riderId }),
    );
  });
  await assertSucceeds(
    updateDoc(
      doc(dbFor(riderId), `stations/${stationId}/orders/order-assigned`),
      {
        status: 'out_for_delivery',
        'statusTimes.out_for_delivery': serverTimestamp(),
      },
    ),
  );
});

// ---- store pickup ----

test('customer can place a store pickup order with no delivery fee', async () => {
  const db = dbFor(customerId);
  const batch = writeBatch(db);
  batch.set(
    doc(db, `stations/${stationId}/orders/order-pickup`),
    orderData({ fulfillment: 'pickup', deliveryFee: 0, total: 60 }),
  );
  batch.set(doc(db, `stations/${stationId}/counters/orders`), {
    count: 1,
    lastOrderId: 'order-pickup',
  });
  await assertSucceeds(batch.commit());
});

test('store pickup order cannot carry a delivery fee', async () => {
  const db = dbFor(customerId);
  const batch = writeBatch(db);
  batch.set(
    doc(db, `stations/${stationId}/orders/order-pickup`),
    orderData({ fulfillment: 'pickup' }),
  );
  batch.set(doc(db, `stations/${stationId}/counters/orders`), {
    count: 1,
    lastOrderId: 'order-pickup',
  });
  await assertFails(batch.commit());
});

async function seedConfirmedPickup() {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), `stations/${stationId}/orders/order-pickup`),
      orderData({
        fulfillment: 'pickup',
        deliveryFee: 0,
        total: 60,
        status: 'confirmed',
      }),
    );
  });
}

test('station owner can hand over a pickup order and collect the cash', async () => {
  await seedConfirmedPickup();
  await assertSucceeds(
    updateDoc(
      doc(dbFor(ownerId), `stations/${stationId}/orders/order-pickup`),
      {
        status: 'delivered',
        'statusTimes.delivered': serverTimestamp(),
        paymentStatus: 'paid',
        paidAt: serverTimestamp(),
      },
    ),
  );
});

test('station owner cannot assign a rider to a pickup order', async () => {
  await seedConfirmedPickup();
  await assertFails(
    updateDoc(
      doc(dbFor(ownerId), `stations/${stationId}/orders/order-pickup`),
      {
        status: 'rider_assigned',
        'statusTimes.rider_assigned': serverTimestamp(),
        riderId,
        riderName: 'Rider',
      },
    ),
  );
});
