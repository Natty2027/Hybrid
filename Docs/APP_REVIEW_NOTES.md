# App Review notes template — hybrid monetization

Paste into App Store Connect ▸ App Review Information ▸ Notes.

The goal is to pre-empt the reviewer's two questions: *why is there a link out
of the app*, and *does it appear where it shouldn't*. Answer both before they
ask.

---

```
MONETIZATION — IN-APP PURCHASE AND US EXTERNAL LINK

IN-APP PURCHASE
All subscriptions are available through StoreKit in-app purchase on every
storefront. IAP is the default and most prominent purchase path on the paywall.

EXTERNAL PURCHASE LINK (US STOREFRONT ONLY)
On the United States storefront only, the paywall additionally shows a
secondary link to [https://yourdomain.com/subscribe], a website we own and
operate.

REGION GATING
The link is gated at runtime on StoreKit's Storefront.current country code, not
on device locale or IP address. It is not rendered at all on non-US storefronts
— the view is absent from the hierarchy, not merely hidden or disabled. If the
user switches Apple Accounts while the app is running, the link appears or
disappears accordingly via Storefront.updates.

To verify: sign in with a non-US sandbox account and open [Screen name]. The
link will not be present.

DISCLOSURE
Tapping the link presents a sheet stating that the purchase is handled by us
rather than Apple, and that App Store purchase history, subscription
management, refunds, and Family Sharing do not apply. The link opens in the
default browser, not an in-app web view.

PRICING CLAIM
The savings percentage shown is computed at runtime from the in-app price and
the all-inclusive external price after tax, and is rounded down. It is not a
hardcoded string.
  In-app:   [$9.99/month]
  Web:      [$8.49/month, tax inclusive]
  Displayed: [Save 15%]

RESTORE
Restore Purchases is at [Screen name] > [Button]. On an account with no prior
purchases it displays an explicit "No previous purchases were found" message.

DEMO ACCOUNT
Username: [reviewer@yourdomain.com]
Password: [...]
This account has an active [tier] entitlement so gated features are reachable
without a purchase.
```

---

## Screenshots

Your App Store screenshots are reviewed globally, not per storefront. A
screenshot showing the external purchase link is metadata that appears on
non-US storefronts too.

Safest option: do not include the external link in screenshots. Show the IAP
paywall. You lose nothing — nobody chooses an app based on where the subscribe
button points.
