enum Timeframe {
  i1,
  i5,
  i15,
  d1,
  w1,
  m1,
  m3,
  m6,
  y1,
}

extension TimeframeX on Timeframe {
  String get label {
    switch (this) {
      case Timeframe.d1:
        return '1D';
      case Timeframe.w1:
        return '1W';
      case Timeframe.m1:
        return '1M';
      case Timeframe.m3:
        return '3M';
      case Timeframe.m6:
        return '6M';
      case Timeframe.y1:
        return '1Y';
      case Timeframe.i1:
        return '1m';
      case Timeframe.i5:
        return '5m';
      case Timeframe.i15:
        return '15m';
    }
  }

  int get days {
    switch (this) {
      case Timeframe.d1:
        return 1;
      case Timeframe.w1:
        return 7;
      case Timeframe.m1:
        return 30;
      case Timeframe.m3:
        return 90;
      case Timeframe.m6:
        return 180;
      case Timeframe.y1:
        return 365;
      case Timeframe.i1:
        return 1;
      case Timeframe.i5:
        return 5;
      case Timeframe.i15:
        return 15;
    }
  }

  static const List<Timeframe> valuesOrdered = [
    Timeframe.i1,
    Timeframe.i5,
    Timeframe.i15,
    Timeframe.d1,
    Timeframe.w1,
    Timeframe.m1,
    Timeframe.m3,
    Timeframe.m6,
    Timeframe.y1,
  ];

  bool get isIntraday => this == Timeframe.i1 || this == Timeframe.i5 || this == Timeframe.i15;
}
