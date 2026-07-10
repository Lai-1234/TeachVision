"""
Run once to seed the knowledge_base Firestore collection.
Usage: python seed_knowledge_base.py
Requires: backend/.env with GEMINI_API_KEY, and firebase-admin-key.json
"""

import os
import firebase_admin
from firebase_admin import credentials, firestore
from dotenv import load_dotenv

load_dotenv()

KEY_PATH = os.path.join(os.path.dirname(__file__), "firebase-admin-key.json")
cred = credentials.Certificate(KEY_PATH)
firebase_admin.initialize_app(cred)
db = firestore.client()

ARTICLES = [
    {
        "topic": "Fractions",
        "title": "FRACTIONS IN A PIZZA",
        "eyebrow": "MATH IN REAL LIFE",
        "body": (
            "When you cut a pizza into 8 equal slices, each slice is 1/8 of the whole. "
            "If you eat 3 slices, you have eaten 3/8. This is a fraction — a part of a whole. "
            "Adding fractions is like combining slices from the same pizza."
        ),
        "realWorldContext": "Pizza, food sharing, equal portions",
        "yearLevel": 6,
        "iconName": "local_pizza",
    },
    {
        "topic": "Division",
        "title": "RACE CAR SPEED & DIVISION",
        "eyebrow": "SPEED IN REAL LIFE",
        "body": (
            "A race car travels 240 km in 3 hours. To find its speed, divide: 240 ÷ 3 = 80 km/h. "
            "Division tells us how to share a total into equal groups — just like sharing the race distance equally over each hour."
        ),
        "realWorldContext": "Racing, speed calculation, distance",
        "yearLevel": 6,
        "iconName": "speed",
    },
    {
        "topic": "Division",
        "title": "KUCHING TO SIBU: DISTANCE & DIVISION",
        "eyebrow": "MALAYSIAN GEOGRAPHY",
        "body": (
            "The road distance from Kuching to Sibu is about 315 km. "
            "If a bus stops at 5 equally spaced rest stops, divide 315 ÷ 5 = 63 km between each stop. "
            "Division helps us plan journeys fairly."
        ),
        "realWorldContext": "Malaysian geography, travel, distance planning",
        "yearLevel": 6,
        "iconName": "directions_bus",
    },
    {
        "topic": "Percentage",
        "title": "DISCOUNT AT THE PASAR RAYA",
        "eyebrow": "SHOPPING MATHS",
        "body": (
            "A shirt costs RM40 and has a 25% discount. To find the discount: 25/100 × 40 = RM10. "
            "So you pay RM30. Percentages are fractions out of 100 — very useful when shopping at any Malaysian pasar raya!"
        ),
        "realWorldContext": "Shopping, discounts, Malaysian market prices",
        "yearLevel": 6,
        "iconName": "shopping_cart",
    },
    {
        "topic": "Fractions",
        "title": "SHARING KUIH AT HARI RAYA",
        "eyebrow": "CULTURAL MATHS",
        "body": (
            "During Hari Raya, a mother bakes 2 trays of kuih. Each tray is cut into 12 pieces. "
            "She gives 1/4 of all the kuih to neighbours. How many pieces is that? "
            "Total = 24 pieces. 1/4 × 24 = 6 pieces. Fractions help us share fairly during celebrations."
        ),
        "realWorldContext": "Malaysian culture, Hari Raya, food sharing",
        "yearLevel": 6,
        "iconName": "cake",
    },
    {
        "topic": "Mixed Operations",
        "title": "BUILDING A VEGETABLE GARDEN",
        "eyebrow": "MEASUREMENT MATHS",
        "body": (
            "A farmer has a plot 12m long. He divides it into 4 equal sections. "
            "Each section is 12 ÷ 4 = 3m long. He plants vegetables in 3 sections: 3 × 3 = 9m used. "
            "Mixed operations (division then multiplication) help us plan real measurements."
        ),
        "realWorldContext": "Farming, measurement, land division",
        "yearLevel": 6,
        "iconName": "grass",
    },
    {
        "topic": "Fractions",
        "title": "WATER LEVEL IN A DAM",
        "eyebrow": "SCIENCE & MATHS",
        "body": (
            "A dam is 3/4 full. After rain it rises by 1/8. To add these fractions, find a common denominator: "
            "3/4 = 6/8. So 6/8 + 1/8 = 7/8 full. Adding fractions with different denominators is a key Year 6 skill."
        ),
        "realWorldContext": "Malaysian weather, water conservation, environment",
        "yearLevel": 6,
        "iconName": "water",
    },
    {
        "topic": "Percentage",
        "title": "MARKS IN AN EXAM",
        "eyebrow": "SCHOOL LIFE",
        "body": (
            "Ali scores 36 out of 50 in a test. To find his percentage: (36 ÷ 50) × 100 = 72%. "
            "Percentages make it easy to compare scores across different tests with different total marks."
        ),
        "realWorldContext": "School exams, grading, student performance",
        "yearLevel": 6,
        "iconName": "school",
    },
]


def seed():
    col = db.collection("knowledge_base")
    existing = col.get()
    if existing:
        print(f"Collection already has {len(existing)} articles. Skipping seed.")
        return

    for article in ARTICLES:
        col.add(article)
        print(f"  Added: {article['title']}")

    print(f"\nSeeded {len(ARTICLES)} articles into knowledge_base.")


if __name__ == "__main__":
    seed()
