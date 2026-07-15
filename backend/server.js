<<<<<<< HEAD
require('dotenv').config();

=======
>>>>>>> 93a117a63753b89fb90509ced88980623f3359e2
const app = require('./src/app');
const config = require('./src/config');
const { initDB } = require('./src/db/schema');

async function startServer() {
    try {
        await initDB();
        app.listen(config.port, '0.0.0.0', () => {
            console.log(`Backend running on PG Database at http://0.0.0.0:${config.port}`);
        });
    } catch (err) {
        console.error('Failed to start backend:', err);
        process.exit(1);
    }
}

startServer();
