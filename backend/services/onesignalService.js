/**
 * OneSignal Push Notification Service
 *
 * Uses the OneSignal REST API to send push notifications to specific users.
 * No npm package needed — uses the built-in fetch API (Node 18+).
 *
 * Env vars required:
 *   ONESIGNAL_APP_ID     — your OneSignal App ID
 *   ONESIGNAL_REST_API_KEY — your OneSignal REST API key
 */

const ONESIGNAL_API_URL = 'https://onesignal.com/api/v1/notifications';

/**
 * Send a push notification to a specific player (device).
 *
 * @param {string} playerId - The OneSignal player ID of the recipient
 * @param {string} title    - Notification title
 * @param {string} message  - Notification body text
 * @param {object} data     - Optional extra data payload (e.g. { reservationId, type })
 */
export const sendPushNotification = async (playerId, title, message, data = {}) => {
  if (!playerId) {
    console.warn('OneSignal: No player ID provided, skipping push notification');
    return null;
  }

  const appId = process.env.ONESIGNAL_APP_ID;
  const apiKey = process.env.ONESIGNAL_REST_API_KEY;

  if (!appId || !apiKey) {
    console.warn('OneSignal: Missing ONESIGNAL_APP_ID or ONESIGNAL_REST_API_KEY, skipping push');
    return null;
  }

  try {
    const response = await fetch(ONESIGNAL_API_URL, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json; charset=utf-8',
        Authorization: `Basic ${apiKey}`,
      },
      body: JSON.stringify({
        app_id: appId,
        include_player_ids: [playerId],
        headings: { en: title },
        contents: { en: message },
        data,
      }),
    });

    const result = await response.json();

    if (!response.ok) {
      console.error('OneSignal API error:', result);
      return null;
    }

    return result;
  } catch (error) {
    // Push notification failures should never block the main operation
    console.error('OneSignal send failed:', error.message);
    return null;
  }
};
