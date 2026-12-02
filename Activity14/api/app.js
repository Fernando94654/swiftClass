


const express = require('express');
const { Pool } = require('pg');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');


const app = express();
app.use(express.json());


const pool = new Pool({
  host: process.env.DB_HOST,
  port: process.env.DB_PORT,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME
});


const JWT_SECRET = process.env.JWT_SECRET;
const JWT_EXPIRES_IN = process.env.JWT_EXPIRES_IN || '15m';
const JWT_ISSUER = process.env.JWT_ISSUER || 'biblioteca-api';


if (!JWT_SECRET) {
  console.error('Falta la variable JWT_SECRET');
  process.exit(1);
}


// Middleware: valida el token
function verificarToken(req, res, next) {
  const [tipo, token] = (req.headers.authorization || '').split(' ');
  if (tipo !== 'Bearer' || !token) {
    return res.status(401).json({ error: 'Token requerido' });
  }
  try {
    req.usuario = jwt.verify(token, JWT_SECRET, {
      algorithms: ['HS256'],
      issuer: JWT_ISSUER
    });
    next();
  } catch (error) {
    res.status(401).json({ error: 'Token inválido o expirado' });
  }
}


// Middleware: exige un rol
function soloRol(rol) {
  return (req, res, next) => {
    if (req.usuario.rol !== rol) {
      return res.status(403).json({ error: 'Permiso insuficiente' });
    }
    next();
  };
}


// Registro
app.post('/registro', async (req, res) => {
  try {
    const { email, password } = req.body || {};
    if (!email || !password || password.length < 8) {
      return res.status(400).json({ error: 'Email y contraseña (mínimo 8 caracteres) obligatorios' });
    }
    const hash = await bcrypt.hash(password, 12);
    await pool.query(
      'INSERT INTO usuarios (email, password_hash) VALUES ($1, $2)',
      [email, hash]
    );
    res.status(201).json({ mensaje: 'Usuario registrado' });
  } catch (error) {
    if (error.code === '23505') {
      return res.status(409).json({ error: 'El email ya está registrado' });
    }
    console.error('Error en /registro:', error);
    res.status(500).json({ error: 'Error al registrar usuario' });
  }
});


// Login
app.post('/login', async (req, res) => {
  try {
    const { email, password } = req.body || {};
    if (!email || !password) {
      return res.status(400).json({ error: 'Email y contraseña obligatorios' });
    }
    const result = await pool.query(
      'SELECT id, password_hash, rol FROM usuarios WHERE email = $1',
      [email]
    );
    const usuario = result.rows[0];
    const valido = usuario && await bcrypt.compare(password, usuario.password_hash);
    if (!valido) {
      return res.status(401).json({ error: 'Credenciales inválidas' });
    }
    const token = jwt.sign({ rol: usuario.rol }, JWT_SECRET, {
      algorithm: 'HS256',
      subject: String(usuario.id),
      issuer: JWT_ISSUER,
      expiresIn: JWT_EXPIRES_IN
    });
    res.json({ token, tipo: 'Bearer', expira_en: JWT_EXPIRES_IN });
  } catch (error) {
    console.error('Error en /login:', error);
    res.status(500).json({ error: 'Error al iniciar sesión' });
  }
});


// Perfil del usuario autenticado
app.get('/perfil', verificarToken, (req, res) => {
  res.json({ id: req.usuario.sub, rol: req.usuario.rol, exp: req.usuario.exp });
});


// Libros
const MAX_LARGO_TEXTO = 100;


// Convierte el :id de la ruta en entero positivo o null
function parseId(valor) {
  const id = Number(valor);
  return Number.isInteger(id) && id > 0 ? id : null;
}


// Devuelve un mensaje de error si el libro no es válido, o null
function validarLibro({ titulo, autor }) {
  if (typeof titulo !== 'string' || !titulo.trim()) return 'El título es obligatorio';
  if (typeof autor !== 'string' || !autor.trim()) return 'El autor es obligatorio';
  if (titulo.length > MAX_LARGO_TEXTO || autor.length > MAX_LARGO_TEXTO) {
    return `Título y autor deben tener máximo ${MAX_LARGO_TEXTO} caracteres`;
  }
  return null;
}


// Middleware: valida el :id y lo guarda en req.libroId
function requiereIdValido(req, res, next) {
  const id = parseId(req.params.id);
  if (!id) {
    return res.status(400).json({ error: 'El id del libro no es válido' });
  }
  req.libroId = id;
  next();
}


// Middleware: valida el cuerpo del libro
function requiereLibroValido(req, res, next) {
  const error = validarLibro(req.body || {});
  if (error) {
    return res.status(400).json({ error });
  }
  next();
}


app.get('/libros', verificarToken, async (req, res) => {
  try {
    const result = await pool.query('SELECT id, titulo, autor FROM libros ORDER BY id');
    res.json(result.rows);
  } catch (error) {
    console.error('Error en GET /libros:', error);
    res.status(500).json({ error: 'Error al obtener libros' });
  }
});


app.post('/libros', verificarToken, soloRol('admin'), requiereLibroValido, async (req, res) => {
  try {
    const { titulo, autor } = req.body;
    const result = await pool.query(
      'INSERT INTO libros (titulo, autor) VALUES ($1, $2) RETURNING id, titulo, autor',
      [titulo.trim(), autor.trim()]
    );
    res.status(201).json(result.rows[0]);
  } catch (error) {
    console.error('Error en POST /libros:', error);
    res.status(500).json({ error: 'Error al insertar libro' });
  }
});


app.put('/libros/:id', verificarToken, soloRol('admin'), requiereIdValido, requiereLibroValido, async (req, res) => {
  try {
    const { titulo, autor } = req.body;
    const result = await pool.query(
      'UPDATE libros SET titulo = $1, autor = $2 WHERE id = $3 RETURNING id, titulo, autor',
      [titulo.trim(), autor.trim(), req.libroId]
    );
    if (result.rowCount === 0) {
      return res.status(404).json({ error: 'El libro no existe' });
    }
    res.json(result.rows[0]);
  } catch (error) {
    console.error('Error en PUT /libros/:id:', error);
    res.status(500).json({ error: 'Error al actualizar libro' });
  }
});


app.delete('/libros/:id', verificarToken, soloRol('admin'), requiereIdValido, async (req, res) => {
  try {
    const result = await pool.query('DELETE FROM libros WHERE id = $1', [req.libroId]);
    if (result.rowCount === 0) {
      return res.status(404).json({ error: 'El libro no existe' });
    }
    res.status(204).end();
  } catch (error) {
    console.error('Error en DELETE /libros/:id:', error);
    res.status(500).json({ error: 'Error al eliminar libro' });
  }
});


app.listen(3000, () => {
  console.log('Servidor corriendo en puerto 3000');
});
