"""Offline API regression tests; no live Supabase requests."""
import os
import unittest
from unittest.mock import patch

from fastapi.testclient import TestClient

# Use test configuration, even if a real .env file exists.
os.environ['SUPABASE_URL'] = 'https://example.supabase.co'
os.environ['SUPABASE_PUBLISHABLE_KEY'] = 'test-publishable-key'
from main import app


class BackendTests(unittest.TestCase):
    def setUp(self):
        self.client = TestClient(app)
        self.headers = {'Authorization': 'Bearer test-token'}
        self.patcher = patch('main.supabase_request')
        self.request = self.patcher.start()
        self.addCleanup(self.patcher.stop)

    def test_menu(self):
        self.request.return_value = [{'id': 'latte'}]
        response = self.client.get('/menu')
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json(), [{'id': 'latte'}])
        self.assertEqual(self.request.call_args.kwargs['params']['is_available'], 'eq.true')

    def test_get_cart(self):
        self.request.side_effect = [{'id': 'customer'}, []]
        response = self.client.get('/cart', headers=self.headers)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(self.request.call_args.kwargs['params']['select'], 'drink_id,quantity,drinks(*)')
        self.assertEqual(self.request.call_args.kwargs['token'], 'test-token')

    def test_remove_cart_item_only_deletes(self):
        self.request.side_effect = [{'id': 'customer'}, None]
        response = self.client.put('/cart/latte', json={'quantity': 0}, headers=self.headers)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()['quantity'], 0)
        self.assertEqual(self.request.call_count, 2)
        self.assertEqual(self.request.call_args.args[:2], ('DELETE', '/rest/v1/cart_items'))

    def test_set_cart_quantity(self):
        self.request.side_effect = [{'id': 'customer'}, [{'id': 'latte'}], None]
        response = self.client.put('/cart/latte', json={'quantity': 2}, headers=self.headers)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(self.request.call_args.kwargs['payload'], {'user_id': 'customer', 'drink_id': 'latte', 'quantity': 2})

    def test_unavailable_drink(self):
        self.request.side_effect = [{'id': 'customer'}, []]
        response = self.client.put('/cart/latte', json={'quantity': 2}, headers=self.headers)
        self.assertEqual(response.status_code, 404)
        self.assertEqual(self.request.call_count, 2)

    def test_order_history(self):
        self.request.side_effect = [{'id': 'customer'}, []]
        response = self.client.get('/orders', headers=self.headers)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(self.request.call_args.args[:2], ('GET', '/rest/v1/orders'))
        self.assertEqual(self.request.call_args.kwargs['token'], 'test-token')
        self.assertEqual(self.request.call_args.kwargs['params']['order'], 'created_at.desc')

    def test_checkout_forwards_request_id(self):
        request_id = 'af4660de-fc83-4c15-a137-9e4059760b75'
        self.request.side_effect = [{'id': 'customer'}, 'test-order']
        response = self.client.post('/orders', json={'request_id': request_id}, headers=self.headers)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()['order_id'], 'test-order')
        self.assertEqual(self.request.call_args.kwargs['payload'], {'p_request_id': request_id})

    def test_missing_auth(self):
        response = self.client.get('/cart')
        self.assertIn(response.status_code, (401, 403))
        self.request.assert_not_called()


if __name__ == '__main__':
    unittest.main()
