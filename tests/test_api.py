import copy
import http.client
import io
import json
from pathlib import Path
import tempfile
import threading
import time
import unittest
from contextlib import redirect_stdout

from server import Api, ApiError, make_server, month_of, seed_demo


class ApiTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = Path(self.tmp.name) / 'db.json'
        self.api = Api(self.path, rate_limits=False)
        self.user = self.register()
        self.auth = 'Bearer ' + self.user['token']

    def tearDown(self):
        self.tmp.cleanup()

    def call(self, method, path, body=None, auth=None):
        raw = b'' if body is None else json.dumps(body).encode()
        try:
            return self.api.handle(method, path, raw, self.auth if auth is None else auth)
        except ApiError as e:
            return e.status, e.body(), e.headers

    def register(self, address='a@example.com'):
        status, result, _ = self.api.handle('POST', '/auth/register', json.dumps(dict(name='Teste', email=address, password='Senha#2026')).encode())
        self.assertEqual(status, 201)
        return result

    def workout(self):
        return self.call('POST', '/workouts', dict(name='Treino A', description='Peito', exercises=[dict(name='Supino reto', muscleGroup='peito', sets=3, reps=10, restSeconds=60)]))[1]

    def session(self):
        workout = self.workout()
        return self.call('POST', '/sessions', {'workoutId': workout['id']})[1]

    def progress(self, session):
        return dict(performedExercises=[dict(workoutExerciseId=session['plannedExercises'][0]['workoutExerciseId'], sets=[dict(number=1, weightKg=20.25, reps=10)])])

    def complete(self):
        s = self.session()
        self.call('PUT', '/sessions/'+s['id'], self.progress(s))
        return self.call('POST', '/sessions/'+s['id']+'/complete')[1]

    def test_health_public(self):
        self.assertEqual(self.call('GET', '/health', auth='')[:2], (200, {'status':'ok', 'version':'1.0.0'}))

    def test_register_clean_private_profile(self):
        u = self.user['user']
        self.assertEqual(u['monthlyGoal'], 16)
        self.assertNotIn('passwordHash', u)
        self.assertEqual(self.call('GET', '/workouts')[1]['total'], 0)
        self.assertEqual(self.call('GET', '/sessions')[1]['total'], 0)
        self.assertEqual(self.user['expiresIn'], 86400)

    def test_duplicate_email_normalized(self):
        self.assertEqual(self.call('POST', '/auth/register', dict(name='Outro', email=' A@EXAMPLE.COM ', password='Senha#2026'), auth='')[0], 409)

    def test_login_and_logout_one_token_only(self):
        status, second, _ = self.call('POST', '/auth/login', dict(email='a@example.com', password='Senha#2026'), auth='')
        self.assertEqual(status, 200)
        self.assertEqual(self.call('POST', '/auth/logout')[0], 204)
        self.assertEqual(self.call('GET', '/me')[0], 401)
        self.assertEqual(self.call('GET', '/me', auth='Bearer '+second['token'])[0], 200)

    def test_invalid_credentials(self):
        result = self.call('POST', '/auth/login', dict(email='a@example.com', password='Wrong#2026'), auth='')
        self.assertEqual(result[0], 401)
        self.assertEqual(result[1]['error']['code'], 'invalid_credentials')

    def test_auth_precedes_bad_json(self):
        with self.assertRaises(ApiError) as error:
            self.api.handle('POST', '/workouts', b'{', '')
        self.assertEqual(error.exception.status, 401)
        with self.assertRaises(ApiError) as error:
            self.api.handle('POST', '/workouts', b'{', self.auth)
        self.assertEqual(error.exception.status, 400)

    def test_resource_precedes_body(self):
        with self.assertRaises(ApiError) as error:
            self.api.handle('PUT', '/workouts/missing', b'{', self.auth)
        self.assertEqual(error.exception.status, 404)

    def test_token_expiry(self):
        self.api.store.data['tokens'][self.user['token']]['expiresAt'] = time.time()-1
        response = self.call('GET', '/me')
        self.assertEqual(response[1]['error']['code'], 'token_expired')

    def test_profile_required_readonly_and_avatar(self):
        body = dict(name='Marcelo', avatarUrl=None, monthlyGoal=20)
        self.assertEqual(self.call('PUT', '/me', body)[1]['monthlyGoal'], 20)
        self.assertEqual(self.call('PUT', '/me', dict(name='Marcelo'))[0], 422)
        self.assertEqual(self.call('PUT', '/me', dict(body, email='b@example.com'))[0], 422)
        self.assertEqual(self.call('PUT', '/me', dict(body, avatarUrl='http://example.com/a.png'))[0], 422)
        self.assertEqual(self.call('PUT', '/me', dict(body, avatarUrl='https://example.com/a.png'))[0], 200)

    def test_bool_not_integer(self):
        self.assertEqual(self.call('PUT', '/me', dict(name='Marcelo', avatarUrl=None, monthlyGoal=True))[0], 422)

    def test_password_change_preserves_current_revokes_others(self):
        _, other, _ = self.call('POST', '/auth/login', dict(email='a@example.com', password='Senha#2026'), auth='')
        self.assertEqual(self.call('PUT', '/me/password', dict(currentPassword='Wrong#2026', newPassword='Outra#2026'))[0], 422)
        self.assertEqual(self.call('PUT', '/me/password', dict(currentPassword='Senha#2026', newPassword='Senha#2026'))[0], 422)
        self.assertEqual(self.call('PUT', '/me/password', dict(currentPassword='Senha#2026', newPassword='Outra#2026'))[0], 204)
        self.assertEqual(self.call('GET', '/me')[0], 200)
        self.assertEqual(self.call('GET', '/me', auth='Bearer '+other['token'])[0], 401)

    def test_forgot_generic_and_reset_single_use(self):
        with redirect_stdout(io.StringIO()):
            first = self.call('POST', '/auth/forgot-password', {'email':'a@example.com'}, auth='')
        second = self.call('POST', '/auth/forgot-password', {'email':'missing@example.com'}, auth='')
        self.assertEqual(first, second)
        self.assertNotIn('token', first[1])
        token = next(iter(self.api.store.data['resets']))
        body = dict(token=token, newPassword='Nova#2026')
        self.assertEqual(self.call('POST', '/auth/reset-password', body, auth='')[0], 204)
        self.assertEqual(self.call('GET', '/me')[0], 401)
        self.assertEqual(self.call('POST', '/auth/reset-password', body, auth='')[0], 422)
        self.assertEqual(self.call('POST', '/auth/login', dict(email='a@example.com', password='Nova#2026'), auth='')[0], 200)

    def test_expired_reset(self):
        self.api.store.data['resets']['expired'] = dict(userId=self.user['user']['id'], expiresAt=0)
        self.assertEqual(self.call('POST', '/auth/reset-password', dict(token='expired', newPassword='Nova#2026'), auth='')[0], 422)

    def test_workout_lifecycle_and_list_shape(self):
        w = self.workout()
        listing = self.call('GET', '/workouts')[1]
        self.assertEqual(listing['items'][0]['exerciseCount'], 1)
        self.assertNotIn('exercises', listing['items'][0])
        self.assertEqual(self.call('GET', '/workouts/'+w['id'])[1], w)
        body = {k:w[k] for k in ('name','description','exercises')}
        body['name'] = 'Novo treino'
        result = self.call('PUT', '/workouts/'+w['id'], body)[1]
        self.assertEqual(result['exercises'][0]['id'], w['exercises'][0]['id'])
        self.assertEqual(result['createdAt'], w['createdAt'])
        self.assertEqual(self.call('DELETE', '/workouts/'+w['id'])[0], 204)
        self.assertEqual(self.call('DELETE', '/workouts/'+w['id'])[0], 404)

    def test_workout_invalid_nested_is_atomic(self):
        w = self.workout()
        body = {k:copy.deepcopy(w[k]) for k in ('name','exercises')}
        body['name'] = 'Mudou'
        body['exercises'][0]['sets'] = 0
        self.assertEqual(self.call('PUT', '/workouts/'+w['id'], body)[0], 422)
        self.assertEqual(self.call('GET', '/workouts/'+w['id'])[1], w)

    def test_workout_duplicate_foreign_and_creation_ids(self):
        w = self.workout()
        body = dict(name='Treino A', exercises=w['exercises'])
        self.assertEqual(self.call('POST', '/workouts', body)[0], 422)
        body['exercises'] = w['exercises'] * 2
        self.assertEqual(self.call('PUT', '/workouts/'+w['id'], body)[0], 422)
        body['exercises'] = [dict(w['exercises'][0], id='foreign')]
        self.assertEqual(self.call('PUT', '/workouts/'+w['id'], body)[0], 422)

    def test_workout_add_remove_exercise_ids(self):
        w = self.workout()
        e = {k:v for k,v in w['exercises'][0].items() if k != 'id'}
        status, new, _ = self.call('PUT', '/workouts/'+w['id'], dict(name=w['name'], exercises=[e]))
        self.assertEqual(status, 200)
        self.assertNotEqual(new['exercises'][0]['id'], w['exercises'][0]['id'])
        self.assertIsNone(new['description'])

    def test_pagination_filters_unknown_and_repeated(self):
        self.workout()
        self.assertEqual(self.call('GET', '/workouts?q=TREINO&pageSize=1')[1]['total'], 1)
        self.assertEqual(self.call('GET', '/workouts?page=2')[1]['items'], [])
        for query in ('page=0', 'pageSize=101', 'page=1.5', 'unknown=1', 'page=1&page=2'):
            self.assertEqual(self.call('GET', '/workouts?'+query)[0], 422)

    def test_exercise_catalog(self):
        status, page, _ = self.call('GET', '/exercises?q=SUPINO&muscleGroup=peito')
        self.assertEqual(status, 200)
        self.assertGreater(page['total'], 0)
        self.assertTrue(all(e['muscleGroup']=='peito' for e in page['items']))
        self.assertEqual(self.call('GET', '/exercises?q=nothing')[1]['items'], [])
        self.assertEqual(self.call('GET', '/exercises?muscleGroup=invalid')[0], 422)

    def test_only_one_active_and_resume(self):
        s = self.session()
        self.assertEqual(s['status'], 'in_progress')
        self.assertEqual(self.call('POST', '/sessions', {'workoutId':s['workoutId']})[0], 409)
        self.assertEqual(self.call('GET', '/sessions?status=in_progress')[1]['items'][0]['id'], s['id'])

    def test_session_snapshot_survives_workout_edit_and_delete(self):
        s = self.session()
        w = self.call('GET', '/workouts/'+s['workoutId'])[1]
        body = {k:w[k] for k in ('name','exercises')}
        body['name'] = 'Novo nome'
        self.call('PUT', '/workouts/'+w['id'], body)
        self.call('DELETE', '/workouts/'+w['id'])
        self.assertEqual(self.call('GET', '/sessions/'+s['id'])[1], s)
        self.assertEqual(self.call('PUT', '/sessions/'+s['id'], self.progress(s))[0], 200)
        self.assertEqual(self.call('POST', '/sessions/'+s['id']+'/complete')[0], 200)

    def test_progress_counters_replace_and_gaps(self):
        s = self.session()
        p = self.progress(s)
        p['performedExercises'][0]['sets'][0]['number'] = 3
        status, result, _ = self.call('PUT', '/sessions/'+s['id'], p)
        self.assertEqual(status, 200)
        self.assertEqual(result['completedSets'], 1)
        self.assertEqual(result['performedExerciseCount'], 1)
        self.assertIsNone(result['durationSeconds'])
        self.assertEqual(self.call('PUT', '/sessions/'+s['id'], {'performedExercises':[]})[1]['completedSets'], 0)

    def test_progress_invalid_values_atomic(self):
        s = self.session()
        for weight in (-1, 1001, 1.234, True, '20'):
            body = self.progress(s)
            body['performedExercises'][0]['sets'][0]['weightKg'] = weight
            self.assertEqual(self.call('PUT', '/sessions/'+s['id'], body)[0], 422)
        self.assertEqual(self.call('GET', '/sessions/'+s['id'])[1], s)

    def test_duplicate_sets_and_foreign_exercise(self):
        s = self.session()
        body = self.progress(s)
        body['performedExercises'][0]['sets'] *= 2
        self.assertEqual(self.call('PUT', '/sessions/'+s['id'], body)[0], 422)
        body = self.progress(s)
        body['performedExercises'][0]['workoutExerciseId'] = 'other'
        self.assertEqual(self.call('PUT', '/sessions/'+s['id'], body)[0], 422)

    def test_complete_requires_sets_and_is_idempotent(self):
        s = self.session()
        self.assertEqual(self.call('POST', '/sessions/'+s['id']+'/complete')[0], 422)
        self.call('PUT', '/sessions/'+s['id'], self.progress(s))
        first = self.call('POST', '/sessions/'+s['id']+'/complete')
        second = self.call('POST', '/sessions/'+s['id']+'/complete')
        self.assertEqual(first, second)
        self.assertEqual(first[1]['status'], 'completed')
        self.assertEqual(self.call('GET', '/sessions')[1]['total'], 1)
        self.assertEqual(self.call('PUT', '/sessions/'+s['id'], self.progress(s))[0], 409)
        self.assertEqual(self.call('DELETE', '/sessions/'+s['id'])[0], 409)

    def test_cancel_is_idempotent_and_excluded_summary(self):
        s = self.session()
        self.assertEqual(self.call('DELETE', '/sessions/'+s['id'])[0], 204)
        first = self.call('GET', '/sessions/'+s['id'])[1]
        self.assertEqual(self.call('DELETE', '/sessions/'+s['id'])[0], 204)
        self.assertEqual(first, self.call('GET', '/sessions/'+s['id'])[1])
        self.assertEqual(first['status'], 'cancelled')
        self.assertIsNone(first['durationSeconds'])
        self.assertEqual(self.call('POST', '/sessions/'+s['id']+'/complete')[0], 409)
        self.assertEqual(self.call('GET', '/summary')[1]['completedWorkouts'], 0)

    def test_summary_zero_and_over_goal(self):
        empty = self.call('GET', '/summary')[1]
        self.assertEqual(empty['completedWorkouts'], 0)
        self.assertIsNone(empty['lastSession'])
        a = self.complete()
        self.complete()
        self.call('PUT', '/me', dict(name='Teste', avatarUrl=None, monthlyGoal=1))
        summary = self.call('GET', '/summary')[1]
        self.assertEqual(summary['completedWorkouts'], 2)
        self.assertEqual(summary['goalProgressPercent'], 200)
        self.assertEqual(self.call('GET', '/sessions?workoutId='+a['workoutId'])[1]['total'], 1)

    def test_month_timezone_and_bad_filters(self):
        self.assertEqual(month_of('2026-11-01T01:30:00Z'), '2026-10')
        s = self.complete()
        self.api.store.data['sessions'][s['id']]['startedAt'] = '2026-11-01T01:30:00Z'
        self.assertEqual(self.call('GET', '/summary?month=2026-10')[1]['completedWorkouts'], 1)
        self.assertEqual(self.call('GET', '/summary?month=2026-11')[1]['completedWorkouts'], 0)
        for value in ('2026-13', '2026-1', '0000-01', 'bad'):
            self.assertEqual(self.call('GET', '/summary?month='+value)[0], 422)

    def test_account_isolation(self):
        s = self.session()
        other = self.register('other@example.com')
        other_auth = 'Bearer '+other['token']
        for path in ('/sessions/'+s['id'], '/workouts/'+s['workoutId']):
            self.assertEqual(self.call('GET', path, auth=other_auth)[0], 404)
        self.assertEqual(self.call('GET', '/sessions?status=in_progress', auth=other_auth)[1]['total'], 0)
        self.assertEqual(self.call('POST', '/sessions', {'workoutId':s['workoutId']}, auth=other_auth)[0], 404)

    def test_restart_preserves_data_and_password_not_plaintext(self):
        w = self.workout()
        self.api = Api(self.path, rate_limits=False)
        self.assertEqual(self.call('GET', '/workouts/'+w['id'])[1], w)
        stored = self.path.read_text()
        self.assertNotIn('Senha#2026', stored)
        self.assertNotIn('passwordHash', self.call('GET', '/me')[1])

    def test_rate_limit_retry_after(self):
        self.api.rate_limits = True
        for _ in range(10):
            self.assertEqual(self.call('POST', '/auth/login', dict(email='a@example.com', password='Wrong#2026'), auth='')[0], 401)
        status, body, headers = self.call('POST', '/auth/login', dict(email='a@example.com', password='Senha#2026'), auth='')
        self.assertEqual(status, 429)
        self.assertEqual(body['error']['code'], 'too_many_requests')
        self.assertGreater(int(headers['Retry-After']), 0)

    def test_demo_seed_is_idempotent(self):
        seed_demo(self.api)
        seed_demo(self.api)
        self.assertEqual(len(self.api.store.data['users']), 2)
        self.assertEqual(len(self.api.store.data['workouts']), 3)

    def test_no_readonly_state_or_nan_input(self):
        self.assertEqual(self.call('PUT', '/me', dict(id='x', name='Teste', avatarUrl=None, monthlyGoal=16))[0], 422)
        with self.assertRaises(ApiError) as error:
            self.api.handle('PUT', '/me', b'{"monthlyGoal": NaN}', self.auth)
        self.assertEqual(error.exception.status, 400)


class HttpTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.server = make_server(Api(Path(self.tmp.name)/'db.json'), port=0)
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        self.conn = http.client.HTTPConnection('127.0.0.1', self.server.server_port, timeout=5)

    def tearDown(self):
        self.conn.close()
        self.server.shutdown()
        self.server.server_close()
        self.thread.join()
        self.tmp.cleanup()

    def request(self, method, path, body=None, headers=None):
        self.conn.request(method, path, body=body, headers=headers or {})
        res = self.conn.getresponse()
        return res.status, res.read(), dict(res.getheaders())

    def test_http_json_cors_and_empty_204(self):
        status, body, headers = self.request('GET', '/health')
        self.assertEqual(status, 200)
        self.assertEqual(json.loads(body)['status'], 'ok')
        self.assertEqual(headers['Access-Control-Allow-Origin'], '*')
        status, body, headers = self.request('OPTIONS', '/workouts')
        self.assertEqual(status, 204)
        self.assertEqual(body, b'')
        _, body, _ = self.request('POST', '/auth/register', json.dumps(dict(name='Teste', email='http@example.com', password='Senha#2026')), {'Content-Type':'application/json'})
        token = json.loads(body)['token']
        status, body, _ = self.request('POST', '/auth/logout', headers={'Authorization':'Bearer '+token})
        self.assertEqual((status, body), (204, b''))

    def test_http_training_flow_and_persistence(self):
        def request(method, path, body=None, token=None):
            headers = {'Content-Type':'application/json'}
            if token:
                headers['Authorization'] = 'Bearer '+token
            status, raw, response_headers = self.request(method, path, json.dumps(body) if body is not None else None, headers)
            return status, json.loads(raw) if raw else None, response_headers
        status, login, _ = request('POST', '/auth/register', dict(name='Marcelo', email='flow@example.com', password='Senha#2026'))
        self.assertEqual(status, 201)
        token = login['token']
        status, workout, headers = request('POST', '/workouts', dict(name='Treino A', exercises=[dict(name='Supino reto',muscleGroup='peito',sets=3,reps=10,restSeconds=60)]), token)
        self.assertEqual(status, 201)
        self.assertEqual(headers['Location'], '/workouts/'+workout['id'])
        status, session, headers = request('POST', '/sessions', {'workoutId':workout['id']}, token)
        self.assertEqual(status, 201)
        self.assertEqual(headers['Location'], '/sessions/'+session['id'])
        progress = dict(performedExercises=[dict(workoutExerciseId=workout['exercises'][0]['id'],sets=[dict(number=1,weightKg=0,reps=8)])])
        self.assertEqual(request('PUT', '/sessions/'+session['id'], progress, token)[0], 200)
        status, completed, _ = request('POST', '/sessions/'+session['id']+'/complete', token=token)
        self.assertEqual(status, 200)
        self.assertEqual(completed['completedSets'], 1)
        summary = request('GET', '/summary', token=token)[1]
        self.assertEqual(summary['completedWorkouts'], 1)
        self.assertEqual(summary['lastSession']['id'], session['id'])
        self.assertEqual(request('GET', '/sessions', token=token)[1]['total'], 1)
        self.assertEqual(request('DELETE', '/workouts/'+workout['id'], token=token)[0], 204)
        self.assertEqual(request('GET', '/sessions/'+session['id'], token=token)[1], completed)
        restarted = Api(Path(self.tmp.name)/'db.json')
        self.assertEqual(restarted.handle('GET','/summary',authorization='Bearer '+token)[1]['completedWorkouts'], 1)

    def test_http_errors_and_internal_envelope(self):
        self.assertEqual(self.request('GET', '/missing')[0], 404)
        self.assertEqual(self.request('POST', '/auth/login', '{')[0], 400)
        self.assertEqual(self.request('GET', '/me')[0], 401)
        def fail(*args, **kwargs):
            raise RuntimeError('private detail')
        # Simula falha inesperada e verifica que o detalhe interno não é exposto.
        original = Api.handle
        try:
            Api.handle = fail
            status, body, _ = self.request('GET', '/health')
            self.assertEqual(status, 500)
            self.assertEqual(json.loads(body)['error']['code'], 'internal')
            self.assertNotIn(b'private detail', body)
        finally:
            Api.handle = original


if __name__ == '__main__':
    unittest.main()
