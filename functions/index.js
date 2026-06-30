const functions = require('firebase-functions/v1');
const admin = require('firebase-admin');
admin.initializeApp();

const db = admin.firestore();

// ── Rezervasyon oluşturulunca ──
exports.onReservationCreated = functions.firestore
  .document('reservations/{resId}')
  .onCreate(async (snap) => {
    const data = snap.data();
    const userId = data.userId;
    if (!userId) return;

    const userDoc = await db.collection('users').doc(userId).get();
    const token = userDoc.data()?.fcmToken;

    await db.collection('notifications').add({
      userId,
      type: 'reservation_confirmed',
      title: 'Rezervasyon Onaylandı ✅',
      body: `${data.restaurantName} için rezervasyonunuz onaylandı.`,
      read: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    if (!token) return;
    return admin.messaging().send({
      token,
      notification: {
        title: 'Rezervasyon Onaylandı ✅',
        body: `${data.restaurantName} için rezervasyonunuz onaylandı.`,
      },
      android: { notification: { sound: 'default' } },
      apns: { payload: { aps: { sound: 'default' } } },
    });
  });

// ── Rezervasyon iptal edilince ──
exports.onReservationCancelled = functions.firestore
  .document('reservations/{resId}')
  .onUpdate(async (change) => {
    const before = change.before.data();
    const after = change.after.data();
    if (before.status === after.status) return;
    if (after.status !== 'cancelled') return;

    const userId = after.userId;
    if (!userId) return;

    const userDoc = await db.collection('users').doc(userId).get();
    const token = userDoc.data()?.fcmToken;

    await db.collection('notifications').add({
      userId,
      type: 'reservation_cancelled',
      title: 'Rezervasyon İptal Edildi ❌',
      body: `${after.restaurantName} rezervasyonunuz iptal edildi.`,
      read: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    if (!token) return;
    return admin.messaging().send({
      token,
      notification: {
        title: 'Rezervasyon İptal Edildi ❌',
        body: `${after.restaurantName} rezervasyonunuz iptal edildi.`,
      },
      android: { notification: { sound: 'default' } },
      apns: { payload: { aps: { sound: 'default' } } },
    });
  });

// ── Yeni kampanya eklenince ──
exports.onCampaignCreated = functions.firestore
  .document('campaigns/{campId}')
  .onCreate(async (snap) => {
    const data = snap.data();
    if (!data.active) return;

    const usersSnap = await db.collection('users').get();
    const tokens = [];

    for (const userDoc of usersSnap.docs) {
      const userData = userDoc.data();
      if (userData.fcmToken) tokens.push(userData.fcmToken);

      await db.collection('notifications').add({
        userId: userDoc.id,
        type: 'campaign',
        title: `${data.emoji || '🎉'} Yeni Kampanya!`,
        body: `${data.restaurantName}: ${data.title}`,
        read: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }

    if (tokens.length === 0) return;
    return admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title: `${data.emoji || '🎉'} Yeni Kampanya!`,
        body: `${data.restaurantName}: ${data.title}`,
      },
      android: { notification: { sound: 'default' } },
      apns: { payload: { aps: { sound: 'default' } } },
    });
  });