export interface AppDB extends IDBDatabase {}

export function openDB(name: string, version: number): Promise<IDBDatabase> {
  return new Promise((resolve, reject) => {
    const request = indexedDB.open(name, version);
    request.onupgradeneeded = (_event) => {
      // TODO: Define your object stores here, e.g.:
      // const db = request.result;
      // db.createObjectStore('items', { keyPath: 'id', autoIncrement: true });
    };
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
  });
}
