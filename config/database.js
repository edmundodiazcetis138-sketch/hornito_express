// database.js
const mysql = require('mysql2/promise');
const dotenv = require('dotenv');

dotenv.config();

const dbConfig = {
  host: process.env.DB_HOST,
  port: process.env.DB_PORT || 3307,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
  // Agregar estas opciones para resolver el error de autenticación
  authPlugins: {
    mysql_clear_password: () => () => {
      return Buffer.from(process.env.DB_PASSWORD + '\0');
    }
  },
  // Otra opción alternativa
  insecureAuth: true
};

const pool = mysql.createPool(dbConfig);

// Probar la conexión
async function testConnection() {
  try {
    const connection = await pool.getConnection();
    console.log('✅ Conectado a la base de datos elhornitoexpress en puerto 3307');
    connection.release();
    return true;
  } catch (error) {
    console.error('❌ Error conectando a MySQL:', error.message);
    return false;
  }
}

module.exports = { pool, testConnection };