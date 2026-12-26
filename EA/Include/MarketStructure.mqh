#ifndef SMART_TRADER_MARKET_STRUCTURE_MQH
#define SMART_TRADER_MARKET_STRUCTURE_MQH

// SMART TRADER - H1 Market Structure Engine
// Version 1.10

enum ENUM_MARKET_BIAS
{
   BIAS_NEUTRAL = 0,
   BIAS_BULLISH = 1,
   BIAS_BEARISH = -1
};

enum ENUM_SWING_CLASS
{
   SWING_UNDEFINED = 0,
   SWING_HH,
   SWING_HL,
   SWING_LH,
   SWING_LL,
   SWING_EQH,
   SWING_EQL
};

struct SwingPoint
{
   datetime time;
   double price;
   int shift;
   bool isHigh;
};

struct MarketStructureData
{
   SwingPoint lastHigh;
   SwingPoint previousHigh;
   SwingPoint lastLow;
   SwingPoint previousLow;

   ENUM_SWING_CLASS highClass;
   ENUM_SWING_CLASS lowClass;

   ENUM_MARKET_BIAS bias;
   bool valid;
};

// Confirmed Swing High
bool IsSwingHigh(
   const MqlRates &rates[],
   const int shift,
   const int strength
)
{
   int total = ArraySize(rates);

   if(shift - strength < 1 ||
      shift + strength >= total)
      return false;

   double candidate = rates[shift].high;

   for(int i = 1; i <= strength; i++)
   {
      if(candidate <= rates[shift-i].high ||
         candidate <= rates[shift+i].high)
         return false;
   }

   return true;
}

// Confirmed Swing Low
bool IsSwingLow(
   const MqlRates &rates[],
   const int shift,
   const int strength
)
{
   int total = ArraySize(rates);

   if(shift - strength < 1 ||
      shift + strength >= total)
      return false;

   double candidate = rates[shift].low;

   for(int i = 1; i <= strength; i++)
   {
      if(candidate >= rates[shift-i].low ||
         candidate >= rates[shift+i].low)
         return false;
   }

   return true;
}

// Market Structure Detection
bool GetMarketStructure(
   const string symbol,
   const ENUM_TIMEFRAMES timeframe,
   const int lookback,
   const int strength,
   MarketStructureData &result
)
{
   result.valid = false;
   result.bias = BIAS_NEUTRAL;
   result.highClass = SWING_UNDEFINED;
   result.lowClass = SWING_UNDEFINED;

   if(lookback < 20 || strength < 1)
      return false;

   MqlRates rates[];
   ArraySetAsSeries(rates, true);

   int copied = CopyRates(
      symbol,
      timeframe,
      0,
      lookback,
      rates
   );

   if(copied < strength * 2 + 10)
      return false;

   int highCount = 0;
   int lowCount = 0;

   // Find latest confirmed swing points
   for(int shift = strength + 1;
       shift < copied - strength;
       shift++)
   {
      if(IsSwingHigh(rates, shift, strength))
      {
         if(highCount == 0)
         {
            result.lastHigh.time = rates[shift].time;
            result.lastHigh.price = rates[shift].high;
            result.lastHigh.shift = shift;
            result.lastHigh.isHigh = true;
         }
         else if(highCount == 1)
         {
            result.previousHigh.time = rates[shift].time;
            result.previousHigh.price = rates[shift].high;
            result.previousHigh.shift = shift;
            result.previousHigh.isHigh = true;
         }

         highCount++;
      }

      if(IsSwingLow(rates, shift, strength))
      {
         if(lowCount == 0)
         {
            result.lastLow.time = rates[shift].time;
            result.lastLow.price = rates[shift].low;
            result.lastLow.shift = shift;
            result.lastLow.isHigh = false;
         }
         else if(lowCount == 1)
         {
            result.previousLow.time = rates[shift].time;
            result.previousLow.price = rates[shift].low;
            result.previousLow.shift = shift;
            result.previousLow.isHigh = false;
         }

         lowCount++;
      }

      if(highCount >= 2 && lowCount >= 2)
         break;
   }

   if(highCount < 2 || lowCount < 2)
      return false;

   // Classify swing highs
   if(result.lastHigh.price > result.previousHigh.price)
      result.highClass = SWING_HH;
   else if(result.lastHigh.price < result.previousHigh.price)
      result.highClass = SWING_LH;
   else
      result.highClass = SWING_EQH;

   // Classify swing lows
   if(result.lastLow.price > result.previousLow.price)
      result.lowClass = SWING_HL;
   else if(result.lastLow.price < result.previousLow.price)
      result.lowClass = SWING_LL;
   else
      result.lowClass = SWING_EQL;

   // Determine market bias
   if(result.highClass == SWING_HH &&
      result.lowClass == SWING_HL)
   {
      result.bias = BIAS_BULLISH;
   }
   else if(result.highClass == SWING_LH &&
           result.lowClass == SWING_LL)
   {
      result.bias = BIAS_BEARISH;
   }
   else
   {
      result.bias = BIAS_NEUTRAL;
   }

   result.valid = true;
   return true;
}

// Classification text
string GetSwingClassText(ENUM_SWING_CLASS classification)
{
   switch(classification)
   {
      case SWING_HH: return "HH";
      case SWING_HL: return "HL";
      case SWING_LH: return "LH";
      case SWING_LL: return "LL";
      case SWING_EQH: return "EQH";
      case SWING_EQL: return "EQL";
      default: return "UNDEFINED";
   }
}

string GetMarketBiasText(ENUM_MARKET_BIAS bias)
{
   switch(bias)
   {
      case BIAS_BULLISH: return "BULLISH";
      case BIAS_BEARISH: return "BEARISH";
      default: return "NEUTRAL";
   }
}

#endif
