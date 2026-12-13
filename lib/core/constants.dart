import 'dart:ui' show Color;

// One place for fixed values, so a typo like 'ownr' can never happen.

class Roles {
  static const String superAdmin = 'super_admin';
  static const String owner = 'owner';
  static const String rider = 'rider';
  static const String customer = 'customer';

  static String label(String role) {
    switch (role) {
      case superAdmin:
        return 'Super Admin';
      case owner:
        return 'Station Owner';
      case rider:
        return 'Rider';
      case customer:
        return 'Customer';
      default:
        return 'Unknown';
    }
  }
}

class StationStatus {
  static const String pending = 'pending';
  static const String active = 'active';
  static const String suspended = 'suspended';

  static String label(String status) {
    switch (status) {
      case pending:
        return 'Pending approval';
      case active:
        return 'Active';
      case suspended:
        return 'Suspended';
      default:
        return status;
    }
  }
}

class RequestStatus {
  static const String pending = 'pending';
  static const String approved = 'approved';
  static const String rejected = 'rejected';

  static String label(String status) {
    switch (status) {
      case pending:
        return 'Pending';
      case approved:
        return 'Approved';
      case rejected:
        return 'Rejected';
      default:
        return status;
    }
  }
}

// How a payment option works. The station owner picks one for each option.
class PaymentKind {
  static const String online = 'online'; // pay by QR / transfer, then send reference + receipt
  static const String onDelivery = 'on_delivery'; // pay the rider (cash)

  static String label(String kind) =>
      kind == onDelivery ? 'Pay on delivery' : 'Pay online (QR / transfer)';
}

// Steps of an order. The owner and rider move an order forward in later steps.
class OrderStatus {
  static const String pending = 'pending';
  static const String confirmed = 'confirmed';
  static const String riderAssigned = 'rider_assigned';
  static const String outForDelivery = 'out_for_delivery';
  static const String delivered = 'delivered';
  static const String cancelled = 'cancelled';

  // normal path of an order
  static const List<String> flow = [
    pending,
    confirmed,
    riderAssigned,
    outForDelivery,
    delivered,
  ];

  static String label(String status) {
    switch (status) {
      case pending:
        return 'Order Placed';
      case confirmed:
        return 'Confirmed';
      case riderAssigned:
        return 'Rider Assigned';
      case outForDelivery:
        return 'Out for Delivery';
      case delivered:
        return 'Delivered';
      case cancelled:
        return 'Cancelled';
      default:
        return status;
    }
  }

  static Color color(String status) {
    switch (status) {
      case confirmed:
      case riderAssigned:
        return const Color(0xFF0A4CA0);
      case outForDelivery:
        return const Color(0xFF0E7490);
      case delivered:
        return const Color(0xFF15803D);
      case cancelled:
        return const Color(0xFFB91C1C);
      default:
        return const Color(0xFFB45309); // pending
    }
  }
}

// Has the order been paid? Online payments wait for the owner to check the
// receipt; cash is collected by the rider.
class PaymentStatus {
  static const String unpaid = 'unpaid';
  static const String forVerification = 'for_verification';
  static const String paid = 'paid';

  static String label(String status) {
    switch (status) {
      case paid:
        return 'Paid';
      case forVerification:
        return 'Waiting for verification';
      default:
        return 'Unpaid';
    }
  }

  static Color color(String status) {
    switch (status) {
      case paid:
        return const Color(0xFF15803D);
      case forVerification:
        return const Color(0xFF0A4CA0);
      default:
        return const Color(0xFFB45309);
    }
  }
}
