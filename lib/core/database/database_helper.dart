import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _db;

  DatabaseHelper._();

  Future<Database> get database async {
    _db ??= await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final path = join(await getDatabasesPath(), 'triptrek.db');
    return openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE treks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        region TEXT NOT NULL DEFAULT '',
        country TEXT NOT NULL DEFAULT '',
        start_date TEXT NOT NULL,
        end_date TEXT,
        estimated_duration INTEGER NOT NULL DEFAULT 1,
        difficulty TEXT NOT NULL DEFAULT 'moderate',
        status TEXT NOT NULL DEFAULT 'active',
        cover_image_path TEXT,
        description TEXT NOT NULL DEFAULT '',
        completed_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE entries (
        id TEXT PRIMARY KEY,
        trek_id TEXT NOT NULL,
        date TEXT NOT NULL,
        start_location TEXT NOT NULL DEFAULT '',
        end_location TEXT NOT NULL DEFAULT '',
        distance REAL NOT NULL DEFAULT 0,
        daily_cost REAL NOT NULL DEFAULT 0,
        weather TEXT NOT NULL DEFAULT '',
        villages TEXT NOT NULL DEFAULT '',
        has_water INTEGER NOT NULL DEFAULT 0,
        water_desc TEXT,
        has_resupply INTEGER NOT NULL DEFAULT 0,
        resupply_desc TEXT,
        accommodation_type TEXT NOT NULL DEFAULT 'bivouac',
        accommodation_name TEXT,
        accommodation_price REAL,
        accommodation_desc TEXT,
        notes TEXT NOT NULL DEFAULT '',
        d_plus REAL NOT NULL DEFAULT 0,
        d_minus REAL NOT NULL DEFAULT 0,
        alt_min REAL NOT NULL DEFAULT 0,
        alt_max REAL NOT NULL DEFAULT 0,
        gpx_content TEXT,
        FOREIGN KEY (trek_id) REFERENCES treks (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE entry_photos (
        id TEXT PRIMARY KEY,
        entry_id TEXT NOT NULL,
        image_path TEXT NOT NULL,
        caption TEXT NOT NULL DEFAULT '',
        sort_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (entry_id) REFERENCES entries (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE gear_items (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        weight INTEGER NOT NULL DEFAULT 0,
        price REAL NOT NULL DEFAULT 0,
        brand TEXT NOT NULL DEFAULT '',
        model_name TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        affiliate_link TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE pack_items (
        id TEXT PRIMARY KEY,
        trek_id TEXT NOT NULL,
        gear_item_id TEXT NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1,
        is_used INTEGER,
        is_useful INTEGER,
        keep_for_next INTEGER,
        optimization_notes TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (trek_id) REFERENCES treks (id) ON DELETE CASCADE,
        FOREIGN KEY (gear_item_id) REFERENCES gear_items (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE shopping_items (
        id TEXT PRIMARY KEY,
        trek_id TEXT NOT NULL,
        name TEXT NOT NULL,
        estimated_price REAL NOT NULL DEFAULT 0,
        is_purchased INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (trek_id) REFERENCES treks (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE food_items (
        id TEXT PRIMARY KEY,
        trek_id TEXT NOT NULL,
        name TEXT NOT NULL,
        quantity REAL NOT NULL DEFAULT 1,
        remaining_quantity REAL NOT NULL DEFAULT 1,
        unit TEXT NOT NULL DEFAULT 'g',
        weight INTEGER NOT NULL DEFAULT 0,
        price REAL NOT NULL DEFAULT 0,
        category TEXT NOT NULL DEFAULT 'snacks',
        is_packed INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (trek_id) REFERENCES treks (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE recipes (
        id TEXT PRIMARY KEY,
        trek_id TEXT NOT NULL,
        name TEXT NOT NULL,
        cooking_time INTEGER NOT NULL DEFAULT 10,
        instructions TEXT NOT NULL DEFAULT '',
        photo_path TEXT,
        FOREIGN KEY (trek_id) REFERENCES treks (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE recipe_ingredients (
        id TEXT PRIMARY KEY,
        recipe_id TEXT NOT NULL,
        food_item_id TEXT NOT NULL,
        food_name TEXT NOT NULL DEFAULT '',
        quantity REAL NOT NULL DEFAULT 1,
        unit TEXT NOT NULL DEFAULT 'g',
        FOREIGN KEY (recipe_id) REFERENCES recipes (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE gas_cartridges (
        id TEXT PRIMARY KEY,
        trek_id TEXT NOT NULL,
        type TEXT NOT NULL DEFAULT '230ml',
        total_minutes INTEGER NOT NULL DEFAULT 90,
        used_minutes INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        FOREIGN KEY (trek_id) REFERENCES treks (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE recipe_history (
        id TEXT PRIMARY KEY,
        recipe_id TEXT NOT NULL,
        trek_id TEXT NOT NULL,
        entry_id TEXT,
        prepared_at TEXT NOT NULL,
        gas_used_minutes INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (trek_id) REFERENCES treks (id) ON DELETE CASCADE
      )
    ''');
  }
}
