
#ifndef SMART_TRADER_MARKET_STRUCTURE_MQH
#define SMART_TRADER_MARKET_STRUCTURE_MQH

//+------------------------------------------------------------------+
//| SMART TRADER - Market Structure Engine                           |
//| Version 1.00                                                     |
//| Timeframe: H1                                                    |
//+------------------------------------------------------------------+

enum ENUM_MARKET_BIAS
{
   BIAS_NEUTRAL = 0,
   BIAS_BULLISH = 1,
   BIAS_BEARISH = -1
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

   ENUM_MARKET_BIAS bias;

   bool valid;
};

//--- Confirmed swing detection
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
      if(candidate <= rates[shift-i].high)
         return false;

      if(candidate <= rates[shift+i].high)
         return false;
   }

   return true;
}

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
      if(candidate >= rates[shift-i].low)
         return false;

      if(candidate >= rates[shift+i].low)
         return false;
   }

   return true;
}

//--- Find latest confirmed swings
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

   bool higherHigh =
      result.lastHigh.price > result.previousHigh.price;

   bool higherLow =
      result.lastLow.price > result.previousLow.price;

   bool lowerHigh =
      result.lastHigh.price < result.previousHigh.price;

   bool lowerLow =
      result.lastLow.price < result.previousLow.price;

   if(higherHigh && higherLow)
      result.bias = BIAS_BULLISH;
   else if(lowerHigh && lowerLow)
      result.bias = BIAS_BEARISH;
   else
      result.bias = BIAS_NEUTRAL;

   result.valid = true;

   return true;
}

#endif
