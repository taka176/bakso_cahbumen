// Pastikan database db_bakso_cahbumen sudah di-import sebelum menjalankan server.
import app from './app';
import { checkDatabaseConnection } from './config/database';

const PORT = process.env.PORT || 5000;

const startServer = async () => {
  await checkDatabaseConnection();
  app.listen(PORT, () => {
    console.log(`🚀 Server Bakso Cahbumen berjalan di http://localhost:${PORT}`);
  });
};

startServer();
