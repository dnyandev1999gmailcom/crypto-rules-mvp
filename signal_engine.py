import ccxt, json
import pandas as pd
import numpy as np

def detect_pattern(row, prev):
    body = abs(row['close'] - row['open'])
    lower_wick = min(row['open'], row['close']) - row['low']
    upper_wick = row['high'] - max(row['open'], row['close'])
    
    if (prev['close'] < prev['open']) and (row['close'] > row['open']) and \
       (row['close'] > prev['open']) and (row['open'] < prev['close']):
        return "Bullish Engulfing (तेजीचे संकेत)"
    if (lower_wick > 2 * body) and (upper_wick < body):
        return "Hammer (खालून खरेदीचा दबाव)"
    if (upper_wick > 2 * body) and (lower_wick < body):
        return "Shooting Star (वरून विक्रीचा दबाव)"
    return "कोणताही खास पॅटर्न नाही"

def analyze_asset(exchange_id, symbol, timeframe):
    exchange = getattr(ccxt, exchange_id)()
    bars = exchange.fetch_ohlcv(symbol, timeframe=timeframe, limit=300)
    df = pd.DataFrame(bars, columns=['ts', 'open', 'high', 'low', 'close', 'volume'])
    
    df['ema_50'] = df['close'].ewm(span=50, adjust=False).mean()
    df['sma_200'] = df['close'].rolling(window=200).mean()
    
    delta = df['close'].diff()
    gain = delta.where(delta > 0, 0).rolling(window=14).mean()
    loss = (-delta.where(delta < 0, 0)).rolling(window=14).mean()
    df['rsi'] = 100 - (100 / (1 + (gain / loss)))
    
    tr = np.maximum(df['high'] - df['low'], 
         np.maximum(abs(df['high'] - df['close'].shift(1)), abs(df['low'] - df['close'].shift(1))))
    df['atr'] = tr.rolling(window=14).mean()
    df['vol_ma20'] = df['volume'].rolling(window=20).mean()
    
    row, prev = df.iloc[-1], df.iloc[-2]
    entry = float(row['close'])
    atr = float(row['atr'])
    
    recent_high = round(float(df['high'].tail(24).max()), 2)
    recent_low = round(float(df['low'].tail(24).min()), 2)
    pattern = detect_pattern(row, prev)

    uptrend = (entry > row['ema_50']) and (row['ema_50'] > row['sma_200'])
    momentum_buy = 42 <= row['rsi'] <= 62
    vol_confirm = row['volume'] >= (1.1 * row['vol_ma20'])
    
    if uptrend and momentum_buy and vol_confirm:
        sig = "BUY"
        reason = "50 EMA > 200 SMA अपट्रेंड + RSI संतुलित + चांगला व्हॉल्यूम"
    elif (entry < row['ema_50']) or (row['rsi'] > 75):
        sig = "SELL"
        reason = "किंमत 50 EMA खाली आली किंवा RSI अति-खरेदी (>75) पातळीवर"
    else:
        sig = "WAIT"
        reason = "स्पष्ट ट्रेंड आणि व्हॉल्यूमची प्रतीक्षा आहे"

    sl = round(entry - (1.5 * atr), 2)
    risk = entry - sl
    targets = [round(entry + (risk * m), 2) for m in [1.0, 1.5, 2.0, 2.5, 3.0]]

    wins, losses, in_trade, t_entry, t_sl, t_tp2 = 0, 0, False, 0, 0, 0
    for i in range(200, len(df)):
        r = df.iloc[i]
        if not in_trade and (r['close'] > r['ema_50'] > r['sma_200']) and (42 <= r['rsi'] <= 62):
            in_trade, t_entry = True, r['close']
            t_sl, t_tp2 = t_entry - (1.5 * r['atr']), t_entry + (2.25 * r['atr'])
        elif in_trade:
            if r['low'] <= t_sl: losses, in_trade = losses + 1, False
            elif r['high'] >= t_tp2: wins, in_trade = wins + 1, False

    total = wins + losses
    return {
        "symbol": symbol,
        "price": round(entry, 2),
        "high": recent_high,
        "low": recent_low,
        "pattern": pattern,
        "signal": sig,
        "reason": reason,
        "rsi": round(float(row['rsi']), 1),
        "stopLoss": sl,
        "targets": targets,
        "winRate": round((wins / total) * 100, 1) if total > 0 else 0.0,
        "totalTrades": total
    }

output = {"1h": [], "4h": []}
for tf in ["1h", "4h"]:
    for sym in ["BTC/USDT", "ETH/USDT", "PAXG/USDT"]:
        try:
            output[tf].append(analyze_asset("binance", sym, tf))
        except Exception as e:
            print(f"Error {sym}: {e}")

with open("signals.json", "w") as f:
    json.dump(output, f, indent=2)
