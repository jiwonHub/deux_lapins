class NotificationPreferences {
  const NotificationPreferences({
    this.orderUpdates = true,
    this.newArrivals = true,
    this.promotions = false,
  });

  final bool orderUpdates;
  final bool newArrivals;
  final bool promotions;

  NotificationPreferences copyWith({
    bool? orderUpdates,
    bool? newArrivals,
    bool? promotions,
  }) => NotificationPreferences(
    orderUpdates: orderUpdates ?? this.orderUpdates,
    newArrivals: newArrivals ?? this.newArrivals,
    promotions: promotions ?? this.promotions,
  );
}