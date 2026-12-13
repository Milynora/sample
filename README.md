# H2Go

H2Go is a Flutter app for water ordering and delivery with separate customer,
station owner, rider, and administrator experiences. Most operational data is
read from and written to Firebase Firestore. Authentication uses Firebase
Authentication; payment instructions and uploaded images use the configured
payment-method and Cloudinary services.

## Run locally

```shell
flutter pub get
flutter run
```

Run the analyzer and widget tests with:

```shell
flutter analyze
flutter test
```

## Preview flows

- Sign in from the initial screen, or choose a role after tapping **Create
  account** to register as a customer, station owner, or rider.
- Customers can browse nearby stations, add refills to a cart, select an
  address and payment method, place a sample order, and view order tracking.
- Station owners can review sales and orders, advance order statuses, manage
  products, and preview reports and subscription plans.
- Riders can review assigned deliveries and advance delivery statuses.
- Administrators can manage stations and users and approve or reject
  subscription requests.

Push notifications, maps, payment processing, and rider earnings are not
implemented. Online payments currently record a reference and receipt for
station verification; the app does not process money. Sales reports are derived
from completed station orders. The rider profile still has unavailable rating
and earnings metrics, and some profile and station settings are informational
only.
