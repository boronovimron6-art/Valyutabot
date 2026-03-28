import telebot
import requests
import sqlite3
from telebot import types

# --- TOKENINGIZ ---
TOKEN = '8606825506:AAE8vv8NAb8QNWd6gJpa0kkmN9VEmtvSjdA'

bot = telebot.TeleBot(TOKEN)

# Ma'lumotlar bazasini sozlash
def init_db():
    conn = sqlite3.connect('users.db', check_same_thread=False)
    cursor = conn.cursor()
    cursor.execute('CREATE TABLE IF NOT EXISTS users (user_id INTEGER PRIMARY KEY)')
    conn.commit()
    return conn

db_conn = init_db()

# MB rasmiy kurslarini olish
def get_rates():
    try:
        url = "https://cbu.uz/uz/arkhiv-kursov-valyut/json/"
        res = requests.get(url, timeout=10)
        return res.json()
    except:
        return None

@bot.message_handler(commands=['start'])
def start(m):
    # Foydalanuvchini bazaga qo'shish
    cursor = db_conn.cursor()
    cursor.execute('INSERT OR IGNORE INTO users (user_id) VALUES (?)', (m.chat.id,))
    db_conn.commit()
    
    markup = types.ReplyKeyboardMarkup(resize_keyboard=True)
    markup.add("📊 Kurslar", "🧮 Kalkulyator")
    bot.send_message(m.chat.id, f"Salom {m.from_user.first_name}! Yangi botingiz ishga tushdi. 🚀", reply_markup=markup)

@bot.message_handler(func=lambda m: m.text == "📊 Kurslar")
def show_rates(m):
    data = get_rates()
    if data:
        msg = "🏛 **Markaziy Bank rasmiy kurslari:**\n\n"
        for ccy in ['USD', 'EUR', 'RUB']:
            item = next(i for i in data if i['Ccy'] == ccy)
            msg += f"🔹 {item['CcyNm_UZ']}: **{item['Rate']}** so'm\n"
        bot.send_message(m.chat.id, msg, parse_mode="Markdown")
    else:
        bot.send_message(m.chat.id, "Ma'lumot olishda xatolik yuz berdi.")

@bot.message_handler(func=lambda m: m.text.replace('.', '', 1).isdigit())
def calculator(m):
    data = get_rates()
    if data:
        usd = float(next(i for i in data if i['Ccy'] == 'USD')['Rate'])
        amount = float(m.text)
        bot.reply_to(m, f"🧮 {amount:,.0f} USD ➡️ {amount*usd:,.2f} so'm")

if __name__ == "__main__":
    bot.infinity_polling()
