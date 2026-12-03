"""Treinaê mock API v1 — Python 3.10+, somente biblioteca padrão."""
from __future__ import annotations

import argparse
import copy
import hashlib
import hmac
import json
import math
import os
from pathlib import Path
import re
import secrets
import threading
import time
from datetime import datetime, timedelta, timezone
from decimal import Decimal
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

UTC = timezone.utc
SAO_PAULO = timezone(timedelta(hours=-3))  # São Paulo: UTC-3, sem horário de verão desde 2019.
GROUPS = ('peito', 'costas', 'pernas', 'ombros', 'biceps', 'triceps', 'abdomen', 'outros')
CATALOG = [dict(id=f'ex_{i:02}', name=n, muscleGroup=g) for i, (n, g) in enumerate([
    ('Supino reto', 'peito'), ('Supino inclinado', 'peito'), ('Crucifixo', 'peito'),
    ('Puxada frontal', 'costas'), ('Remada baixa', 'costas'), ('Agachamento livre', 'pernas'),
    ('Leg press', 'pernas'), ('Cadeira extensora', 'pernas'), ('Desenvolvimento', 'ombros'),
    ('Elevação lateral', 'ombros'), ('Rosca direta', 'biceps'), ('Tríceps na polia', 'triceps'),
    ('Abdominal', 'abdomen'), ('Panturrilha em pé', 'pernas')], 1)]


def now():
    return datetime.now(UTC).isoformat(timespec='microseconds').replace('+00:00', 'Z')


def identifier(prefix):
    return prefix + '_' + secrets.token_hex(8)


def password_hash(password, salt=None):
    salt = salt or secrets.token_hex(16)
    digest = hashlib.pbkdf2_hmac('sha256', password.encode(), bytes.fromhex(salt), 120000).hex()
    return salt + ':' + digest


def password_matches(password, stored):
    return hmac.compare_digest(password_hash(password, stored.split(':')[0]), stored)


class ApiError(Exception):
    def __init__(self, status, code, message, fields=None, headers=None):
        self.status, self.code, self.message = status, code, message
        self.fields, self.headers = fields, headers or {}

    def body(self):
        result = {'code': self.code, 'message': self.message}
        if self.fields is not None:
            result['fields'] = self.fields
        return {'error': result}


def invalid(field, message='Valor inválido.'):
    raise ApiError(422, 'validation', 'Confira os dados informados.', {field: message})


def shape(value, allowed, required=(), prefix=''):
    if not isinstance(value, dict):
        invalid(prefix.rstrip('.') or 'body', 'Envie um objeto JSON.')
    for key in value:
        if key not in allowed:
            invalid(prefix + key, 'Campo desconhecido ou somente leitura.')
    for key in required:
        if key not in value:
            invalid(prefix + key, 'Campo obrigatório.')


def text(value, field, lo=0, hi=100, optional=False, trim=True):
    if optional and value is None:
        return None
    if not isinstance(value, str):
        invalid(field, 'Informe um texto.')
    value = value.strip() if trim else value
    if optional and not value:
        return None
    if not lo <= len(value) <= hi:
        invalid(field, f'Informe de {lo} a {hi} caracteres.')
    return value


def integer(value, field, lo, hi):
    if type(value) is not int or not lo <= value <= hi:
        invalid(field, f'Informe um número inteiro de {lo} a {hi}.')
    return value


def email(value):
    value = text(value, 'email', 3, 254).lower()
    if not re.fullmatch(r'[^\s@]+@[^\s@]+\.[^\s@]+', value):
        invalid('email', 'Informe um e-mail válido.')
    return value


def password(value, field='password'):
    return text(value, field, 8, 128, trim=False)


def month(value):
    if not isinstance(value, str) or not re.fullmatch(r'[0-9]{4}-(0[1-9]|1[0-2])', value) or value[:4] == '0000':
        invalid('month', 'Use o formato YYYY-MM, com ano e mês válidos.')
    return value


def month_of(instant):
    return datetime.fromisoformat(instant.replace('Z', '+00:00')).astimezone(SAO_PAULO).strftime('%Y-%m')


def public_user(user):
    return {k: user[k] for k in ('id', 'name', 'email', 'avatarUrl', 'monthlyGoal', 'createdAt')}


class Store:
    def __init__(self, path):
        self.path = Path(path)
        self.lock = threading.RLock()
        self.data = json.loads(self.path.read_text('utf-8')) if self.path.exists() else {
            'users': {}, 'tokens': {}, 'resets': {}, 'workouts': {}, 'sessions': {}}

    def save(self):
        self.path.parent.mkdir(parents=True, exist_ok=True)
        temporary = self.path.with_suffix('.tmp')
        temporary.write_text(json.dumps(self.data, ensure_ascii=False, indent=2, allow_nan=False), 'utf-8')
        os.replace(temporary, self.path)


class Api:
    def __init__(self, path, rate_limits=True):
        self.store = Store(path)
        self.rate_limits = rate_limits
        self.attempts = {}

    def limit(self, key, maximum, seconds):
        if not self.rate_limits:
            return
        current = time.time()
        attempts = [t for t in self.attempts.get(key, []) if t > current - seconds]
        self.attempts[key] = attempts
        if len(attempts) >= maximum:
            retry = max(1, math.ceil(attempts[0] + seconds - current))
            raise ApiError(429, 'too_many_requests', 'Muitas tentativas. Aguarde e tente novamente.', headers={'Retry-After': str(retry)})
        attempts.append(current)

    def parse(self, raw):
        if not raw:
            return {}
        try:
            return json.loads(raw.decode('utf-8'), parse_constant=lambda _: (_ for _ in ()).throw(ValueError()))
        except (ValueError, UnicodeError):
            raise ApiError(400, 'bad_request', 'JSON malformado.')

    def no_body(self, raw):
        self.parse(raw)
        if raw.strip():
            invalid('body', 'Esta operação não recebe corpo.')

    def authenticate(self, authorization):
        if not authorization.startswith('Bearer '):
            raise ApiError(401, 'unauthorized', 'Entre na sua conta para continuar.')
        token = authorization[7:]
        entry = self.store.data['tokens'].get(token)
        if entry is None:
            raise ApiError(401, 'unauthorized', 'Token inválido ou encerrado.')
        if entry['expiresAt'] <= time.time():
            raise ApiError(401, 'token_expired', 'Seu acesso expirou. Entre novamente.')
        return self.store.data['users'][entry['userId']], token

    def login_result(self, user):
        token = identifier('tok')
        self.store.data['tokens'][token] = {'userId': user['id'], 'expiresAt': time.time() + 86400}
        return {'token': token, 'expiresIn': 86400, 'user': public_user(user)}

    def revoke(self, uid, keep=None):
        for token, entry in list(self.store.data['tokens'].items()):
            if entry['userId'] == uid and token != keep:
                del self.store.data['tokens'][token]

    def owned(self, collection, rid, uid):
        item = self.store.data[collection].get(rid)
        if item is None or item['userId'] != uid:
            raise ApiError(404, 'not_found', 'Recurso não encontrado.')
        return item

    @staticmethod
    def public(item):
        return {k: copy.deepcopy(v) for k, v in item.items() if k != 'userId'}

    def handle(self, method, target, raw=b'', authorization='', ip='127.0.0.1'):
        with self.store.lock:
            # Uma requisição falha não deixa alterações parciais na memória ou no arquivo.
            previous = copy.deepcopy(self.store.data)
            try:
                result = self.route(method, target, raw, authorization, ip)
                if self.store.data != previous:
                    self.store.save()
                return result
            except Exception:
                self.store.data = previous
                raise

    def query(self, query, allowed):
        for key, values in query.items():
            if key not in allowed or len(values) != 1:
                invalid(key, 'Parâmetro desconhecido ou repetido.')
        return {k: v[0].strip() for k, v in query.items()}

    def pagination(self, q):
        result = []
        for key, default, upper in [('page', '1', 2147483647), ('pageSize', '20', 100)]:
            value = q.get(key, default)
            if not re.fullmatch(r'[0-9]+', value) or len(value) > 10:
                invalid(key, 'Informe um número inteiro válido.')
            result.append(integer(int(value), key, 1, upper))
        return result

    def page(self, items, q):
        page, size = self.pagination(q)
        return {'items': items[(page-1)*size:page*size], 'page': page, 'pageSize': size, 'total': len(items)}

    def workout_body(self, body, old=None):
        shape(body, ('name', 'description', 'exercises'), ('name', 'exercises'))
        result = {'name': text(body['name'], 'name', 2, 100),
                  'description': text(body.get('description'), 'description', hi=300, optional=True)}
        exercises = body['exercises']
        if not isinstance(exercises, list) or not 1 <= len(exercises) <= 30:
            invalid('exercises', 'Informe de 1 a 30 exercícios.')
        known = {e['id'] for e in old['exercises']} if old else set()
        used = set()
        output = []
        for i, item in enumerate(exercises):
            prefix = f'exercises[{i}].'
            allowed = ('name', 'muscleGroup', 'sets', 'reps', 'restSeconds', 'note') + (('id',) if old else ())
            shape(item, allowed, ('name', 'muscleGroup', 'sets', 'reps', 'restSeconds'), prefix)
            eid = item.get('id') if 'id' in item else identifier('wex')
            if 'id' in item and (not isinstance(eid, str) or eid not in known or eid in used):
                invalid(prefix+'id', 'ID repetido ou não pertencente à ficha.')
            used.add(eid)
            group = text(item['muscleGroup'], prefix+'muscleGroup', 1, 20)
            if group not in GROUPS:
                invalid(prefix+'muscleGroup', 'Grupo muscular inválido.')
            output.append({'id': eid, 'name': text(item['name'], prefix+'name', 2, 100),
                           'muscleGroup': group, 'sets': integer(item['sets'], prefix+'sets', 1, 20),
                           'reps': integer(item['reps'], prefix+'reps', 1, 100),
                           'restSeconds': integer(item['restSeconds'], prefix+'restSeconds', 0, 600),
                           'note': text(item.get('note'), prefix+'note', hi=500, optional=True)})
        result['exercises'] = output
        return result

    def progress_body(self, body, session):
        shape(body, ('performedExercises', 'note'), ('performedExercises',))
        items = body['performedExercises']
        if not isinstance(items, list):
            invalid('performedExercises', 'Informe uma lista.')
        planned = {e['workoutExerciseId']: e for e in session['plannedExercises']}
        used = set()
        output = []
        for i, item in enumerate(items):
            p = f'performedExercises[{i}].'
            shape(item, ('workoutExerciseId', 'sets'), ('workoutExerciseId', 'sets'), p)
            eid = item['workoutExerciseId']
            if not isinstance(eid, str) or eid not in planned or eid in used:
                invalid(p+'workoutExerciseId', 'Exercício repetido ou não pertencente à sessão.')
            used.add(eid)
            sets = item['sets']
            if not isinstance(sets, list) or not sets or len(sets) > planned[eid]['plannedSets']:
                invalid(p+'sets', 'Informe séries concluídas dentro do planejamento.')
            numbers, rows = set(), []
            for j, row in enumerate(sets):
                s = p + f'sets[{j}].'
                shape(row, ('number', 'weightKg', 'reps'), ('number', 'weightKg', 'reps'), s)
                number = integer(row['number'], s+'number', 1, planned[eid]['plannedSets'])
                if number in numbers:
                    invalid(s+'number', 'Número da série repetido.')
                numbers.add(number)
                weight = row['weightKg']
                if type(weight) not in (int, float) or not math.isfinite(weight) or not 0 <= weight <= 1000:
                    invalid(s+'weightKg', 'Informe uma carga de 0 a 1000 kg.')
                if Decimal(str(weight)) != Decimal(str(weight)).quantize(Decimal('0.01')):
                    invalid(s+'weightKg', 'Use até duas casas decimais.')
                rows.append({'number': number, 'weightKg': weight,
                             'reps': integer(row['reps'], s+'reps', 1, 100)})
            output.append({'workoutExerciseId': eid, 'sets': rows})
        return {'performedExercises': output, 'note': text(body.get('note'), 'note', hi=1000, optional=True),
                'completedSets': sum(len(e['sets']) for e in output), 'performedExerciseCount': len(output)}

    def route(self, method, target, raw, authorization, ip):
        url = urlsplit(target)
        path = url.path
        query = parse_qs(url.query, keep_blank_values=True)
        data = self.store.data
        if method == 'GET' and path == '/health':
            self.query(query, ())
            return 200, {'status': 'ok', 'version': '1.0.0'}, {}
        if method == 'POST' and path in ('/auth/register', '/auth/login', '/auth/forgot-password', '/auth/reset-password'):
            self.query(query, ())
            if path == '/auth/register':
                self.limit(('register', ip), 5, 60)
                body = self.parse(raw)
                shape(body, ('name', 'email', 'password'), ('name', 'email', 'password'))
                name = text(body['name'], 'name', 2, 100)
                address, secret = email(body['email']), password(body['password'])
                if any(u['email'] == address for u in data['users'].values()):
                    raise ApiError(409, 'conflict', 'Este e-mail já está cadastrado.')
                uid = identifier('usr')
                user = dict(id=uid, name=name, email=address, avatarUrl=None, monthlyGoal=16,
                            createdAt=now(), passwordHash=password_hash(secret))
                data['users'][uid] = user
                return 201, self.login_result(user), {}
            if path == '/auth/login':
                self.limit(('login', ip), 10, 60)
                body = self.parse(raw)
                shape(body, ('email', 'password'), ('email', 'password'))
                address, secret = email(body['email']), password(body['password'])
                user = next((u for u in data['users'].values() if u['email'] == address), None)
                if user is None or not password_matches(secret, user['passwordHash']):
                    raise ApiError(401, 'invalid_credentials', 'E-mail ou senha incorretos.')
                return 200, self.login_result(user), {}
            if path == '/auth/forgot-password':
                body = self.parse(raw)
                shape(body, ('email',), ('email',))
                address = email(body['email'])
                self.limit(('forgot', ip, address), 5, 3600)
                user = next((u for u in data['users'].values() if u['email'] == address), None)
                if user:
                    token = identifier('reset')
                    data['resets'][token] = {'userId': user['id'], 'expiresAt': time.time()+1800}
                    print(f'\n[MOCK — e-mail simulado para {address}]\nToken de recuperação: {token}\nUse POST /auth/reset-password. Validade: 30 minutos.\n', flush=True)
                return 202, {'message': 'Se houver uma conta com esse e-mail, você receberá as instruções de recuperação.'}, {}
            self.limit(('reset', ip), 10, 60)
            body = self.parse(raw)
            shape(body, ('token', 'newPassword'), ('token', 'newPassword'))
            token = text(body['token'], 'token', 1, 300)
            secret = password(body['newPassword'], 'newPassword')
            entry = data['resets'].get(token)
            if not entry or entry['expiresAt'] <= time.time():
                invalid('token', 'Token inválido, expirado ou já utilizado.')
            user = data['users'][entry['userId']]
            user['passwordHash'] = password_hash(secret)
            del data['resets'][token]
            self.revoke(user['id'])
            return 204, None, {}

        # Rotas desconhecidas devolvem 404; rotas protegidas autenticam antes do corpo.
        known = ((path == '/auth/logout' and method == 'POST') or
                 (path == '/me' and method in ('GET', 'PUT')) or
                 (path == '/me/password' and method == 'PUT') or
                 (path in ('/exercises', '/summary') and method == 'GET') or
                 (path in ('/workouts', '/sessions') and method in ('GET', 'POST')) or
                 (re.fullmatch(r'/workouts/[^/]+', path) and method in ('GET', 'PUT', 'DELETE')) or
                 (re.fullmatch(r'/sessions/[^/]+', path) and method in ('GET', 'PUT', 'DELETE')) or
                 (re.fullmatch(r'/sessions/[^/]+/complete', path) and method == 'POST'))
        if not known:
            raise ApiError(404, 'not_found', 'Rota não encontrada.')
        user, token = self.authenticate(authorization)
        uid = user['id']
        if path == '/auth/logout':
            self.query(query, ())
            self.no_body(raw)
            del data['tokens'][token]
            return 204, None, {}
        if path == '/me':
            self.query(query, ())
            if method == 'GET':
                return 200, public_user(user), {}
            body = self.parse(raw)
            shape(body, ('name', 'avatarUrl', 'monthlyGoal'), ('name', 'avatarUrl', 'monthlyGoal'))
            name = text(body['name'], 'name', 2, 100)
            avatar = text(body['avatarUrl'], 'avatarUrl', hi=2048, optional=True)
            if avatar:
                try:
                    parsed = urlsplit(avatar)
                    valid = parsed.scheme == 'https' and parsed.hostname and not re.search(r'\s', avatar) and not parsed.username and not parsed.password
                    _ = parsed.port
                except ValueError:
                    valid = False
                if not valid:
                    invalid('avatarUrl', 'Informe uma URL HTTPS válida ou null.')
            goal = integer(body['monthlyGoal'], 'monthlyGoal', 1, 100)
            user.update(name=name, avatarUrl=avatar, monthlyGoal=goal)
            return 200, public_user(user), {}
        if path == '/me/password':
            self.query(query, ())
            self.limit(('password', uid), 5, 60)
            body = self.parse(raw)
            shape(body, ('currentPassword', 'newPassword'), ('currentPassword', 'newPassword'))
            current = password(body['currentPassword'], 'currentPassword')
            new = password(body['newPassword'], 'newPassword')
            if not password_matches(current, user['passwordHash']):
                invalid('currentPassword', 'Senha atual incorreta.')
            if current == new:
                invalid('newPassword', 'A nova senha deve ser diferente da atual.')
            user['passwordHash'] = password_hash(new)
            self.revoke(uid, keep=token)
            return 204, None, {}
        if path == '/exercises':
            q = self.query(query, ('q', 'muscleGroup', 'page', 'pageSize'))
            search = text(q.get('q', ''), 'q', hi=100).casefold()
            group = q.get('muscleGroup')
            if group is not None and group not in GROUPS:
                invalid('muscleGroup', 'Grupo muscular inválido.')
            items = [copy.deepcopy(e) for e in CATALOG if search in e['name'].casefold() and (group is None or e['muscleGroup'] == group)]
            items.sort(key=lambda e: (e['name'], e['id']))
            return 200, self.page(items, q), {}
        if path == '/workouts':
            if method == 'GET':
                q = self.query(query, ('q', 'page', 'pageSize'))
                search = text(q.get('q', ''), 'q', hi=100).casefold()
                items = [w for w in data['workouts'].values() if w['userId'] == uid and search in (w['name']+' '+(w['description'] or '')).casefold()]
                items.sort(key=lambda w: w['id'])
                items.sort(key=lambda w: w['updatedAt'], reverse=True)
                summaries = [dict(id=w['id'], name=w['name'], description=w['description'], exerciseCount=len(w['exercises']), updatedAt=w['updatedAt']) for w in items]
                return 200, self.page(summaries, q), {}
            self.query(query, ())
            fields = self.workout_body(self.parse(raw))
            wid, stamp = identifier('wrk'), now()
            item = dict(id=wid, userId=uid, **fields, createdAt=stamp, updatedAt=stamp)
            data['workouts'][wid] = item
            return 201, self.public(item), {'Location': '/workouts/'+wid}
        match = re.fullmatch(r'/workouts/([^/]+)', path)
        if match:
            item = self.owned('workouts', match[1], uid)
            self.query(query, ())
            if method == 'GET':
                return 200, self.public(item), {}
            if method == 'DELETE':
                self.no_body(raw)
                del data['workouts'][item['id']]
                return 204, None, {}
            fields = self.workout_body(self.parse(raw), old=item)
            item.update(fields, updatedAt=now())
            return 200, self.public(item), {}
        if path == '/sessions' and method == 'POST':
            # Estado é validado antes de ler o corpo, como estabelece o contrato.
            if any(s['userId'] == uid and s['status'] == 'in_progress' for s in data['sessions'].values()):
                raise ApiError(409, 'conflict', 'Já existe um treino em andamento.')
            self.query(query, ())
            body = self.parse(raw)
            shape(body, ('workoutId',), ('workoutId',))
            wid = text(body['workoutId'], 'workoutId', 1, 100)
            w = self.owned('workouts', wid, uid)
            sid = identifier('ses')
            planned = [dict(workoutExerciseId=e['id'], name=e['name'], muscleGroup=e['muscleGroup'], plannedSets=e['sets'], plannedReps=e['reps'], restSeconds=e['restSeconds'], note=e['note']) for e in w['exercises']]
            s = dict(id=sid, userId=uid, workoutId=wid, workoutName=w['name'], workoutDescription=w['description'],
                     status='in_progress', startedAt=now(), endedAt=None, durationSeconds=None,
                     plannedExercises=planned, performedExercises=[], note=None, completedSets=0, performedExerciseCount=0)
            data['sessions'][sid] = s
            return 201, self.public(s), {'Location': '/sessions/'+sid}
        if path in ('/sessions', '/summary'):
            allowed = ('month',) if path == '/summary' else ('month', 'status', 'workoutId', 'page', 'pageSize')
            q = self.query(query, allowed)
            selected_month = month(q['month']) if 'month' in q else (month_of(now()) if path == '/summary' else None)
            status = q.get('status', 'completed')
            if status not in ('in_progress', 'completed', 'cancelled'):
                invalid('status', 'Estado de sessão inválido.')
            wid = text(q['workoutId'], 'workoutId', 1, 100) if 'workoutId' in q else None
            items = [s for s in data['sessions'].values() if s['userId'] == uid and s['status'] == status and
                     (selected_month is None or month_of(s['startedAt']) == selected_month) and (wid is None or s['workoutId'] == wid)]
            items.sort(key=lambda s: s['id'])
            items.sort(key=lambda s: s['startedAt'], reverse=True)
            if path == '/summary':
                last = {k: items[0][k] for k in ('id', 'workoutName', 'startedAt', 'durationSeconds')} if items else None
                return 200, dict(month=selected_month, completedWorkouts=len(items), monthlyGoal=user['monthlyGoal'],
                                 goalProgressPercent=float((Decimal(len(items))*100/Decimal(user['monthlyGoal'])).quantize(Decimal('0.01'), rounding='ROUND_HALF_UP')),
                                 totalDurationSeconds=sum(s['durationSeconds'] for s in items), lastSession=last), {}
            keys = ('id', 'workoutId', 'workoutName', 'status', 'startedAt', 'endedAt', 'durationSeconds', 'completedSets', 'performedExerciseCount')
            return 200, self.page([{k: s[k] for k in keys} for s in items], q), {}
        match = re.fullmatch(r'/sessions/([^/]+)(/complete)?', path)
        if match:
            s = self.owned('sessions', match[1], uid)
            complete = bool(match[2])
            if method == 'PUT' and s['status'] != 'in_progress':
                raise ApiError(409, 'conflict', 'Esta sessão não pode ser alterada.')
            if complete and s['status'] == 'cancelled':
                raise ApiError(409, 'conflict', 'Esta sessão foi cancelada.')
            if method == 'DELETE' and s['status'] == 'completed':
                raise ApiError(409, 'conflict', 'Não é possível cancelar uma sessão concluída.')
            self.query(query, ())
            if method == 'GET':
                return 200, self.public(s), {}
            if method == 'PUT':
                s.update(self.progress_body(self.parse(raw), s))
                return 200, self.public(s), {}
            self.no_body(raw)
            if complete:
                if s['status'] == 'completed':
                    return 200, self.public(s), {}
                if s['completedSets'] == 0:
                    invalid('performedExercises', 'Registre ao menos uma série antes de finalizar.')
                ended = now()
                duration = int((datetime.fromisoformat(ended.replace('Z', '+00:00'))-datetime.fromisoformat(s['startedAt'].replace('Z', '+00:00'))).total_seconds())
                s.update(status='completed', endedAt=ended, durationSeconds=max(0, duration))
                return 200, self.public(s), {}
            if s['status'] != 'cancelled':
                s.update(status='cancelled', endedAt=now(), durationSeconds=None)
            return 204, None, {}
        raise ApiError(404, 'not_found', 'Rota não encontrada.')


def make_server(api, host='127.0.0.1', port=8080):
    class Handler(BaseHTTPRequestHandler):
        def log_message(self, fmt, *args):
            # Não registrar corpos, cabeçalhos Authorization nem query strings.
            print(f'[HTTP] {self.command} {urlsplit(self.path).path}', flush=True)

        def do_OPTIONS(self):
            self.send(204, None, {})

        def send(self, status, body, headers):
            payload = b'' if status == 204 else json.dumps(body, ensure_ascii=False, allow_nan=False).encode('utf-8')
            self.send_response(status)
            self.send_header('Access-Control-Allow-Origin', '*')
            self.send_header('Access-Control-Allow-Headers', 'Authorization, Content-Type')
            self.send_header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS')
            self.send_header('Access-Control-Expose-Headers', 'Location, Retry-After')
            self.send_header('Cache-Control', 'no-store')
            if status != 204:
                self.send_header('Content-Type', 'application/json; charset=utf-8')
            self.send_header('Content-Length', str(len(payload)))
            for k, v in headers.items():
                self.send_header(k, v)
            self.end_headers()
            if payload:
                self.wfile.write(payload)

        def dispatch(self):
            try:
                size = int(self.headers.get('Content-Length', '0'))
                if size < 0 or size > 1048576:
                    raise ApiError(400, 'bad_request', 'Corpo da requisição excede o limite de 1 MiB.')
                if self.headers.get('Transfer-Encoding'):
                    raise ApiError(400, 'bad_request', 'Transfer-Encoding não suportado neste mock.')
                raw = self.rfile.read(size)
                response = api.handle(self.command, self.path, raw, self.headers.get('Authorization', ''), self.client_address[0])
                self.send(*response)
            except ApiError as e:
                self.send(e.status, e.body(), e.headers)
            except (ValueError, UnicodeError):
                self.send(400, {'error': {'code': 'bad_request', 'message': 'Requisição inválida.'}}, {})
            except Exception:
                self.send(500, {'error': {'code': 'internal', 'message': 'Falha inesperada no mock.'}}, {})
        do_GET = do_POST = do_PUT = do_DELETE = do_PATCH = dispatch
    return ThreadingHTTPServer((host, port), Handler)


def seed_demo(api):
    with api.store.lock:
        if any(u['email'] == 'marcelo@treinae.dev' for u in api.store.data['users'].values()):
            return
        _, result, _ = api.handle('POST', '/auth/register', json.dumps({'name': 'Marcelo Negrão', 'email': 'marcelo@treinae.dev', 'password': 'Treinae#2026'}).encode())
        auth = 'Bearer ' + result['token']
        for name, desc, rows in [
            ('Treino A', 'Peito e tríceps', [('Supino reto', 'peito'), ('Supino inclinado', 'peito'), ('Tríceps na polia', 'triceps')]),
            ('Treino B', 'Costas e bíceps', [('Puxada frontal', 'costas'), ('Remada baixa', 'costas'), ('Rosca direta', 'biceps')]),
            ('Treino C', 'Pernas e ombros', [('Agachamento livre', 'pernas'), ('Leg press', 'pernas'), ('Elevação lateral', 'ombros')])]:
            body = {'name': name, 'description': desc, 'exercises': [dict(name=n, muscleGroup=g, sets=3, reps=10, restSeconds=60) for n, g in rows]}
            api.handle('POST', '/workouts', json.dumps(body).encode(), auth)
        api.handle('POST', '/auth/logout', authorization=auth)


def main():
    parser = argparse.ArgumentParser(description='Mock local da API Treinaê — Mobile 2')
    parser.add_argument('--host', default='127.0.0.1')
    parser.add_argument('--port', type=int, default=8080)
    parser.add_argument('--data', default=str(Path(__file__).parent / 'data' / 'db.json'))
    parser.add_argument('--empty', action='store_true', help='Não criar conta e fichas de demonstração em banco novo.')
    args = parser.parse_args()
    api = Api(args.data)
    if not args.empty:
        seed_demo(api)
    server = make_server(api, args.host, args.port)
    print(f'Treinaê Mock API — http://{args.host}:{args.port}\nDisponibilidade: GET /health\nDados locais: {api.store.path}\nEncerrar: Ctrl+C', flush=True)
    if not args.empty:
        print('Conta de demonstração inicial: marcelo@treinae.dev / Treinae#2026\nA senha inicial só vale se você ainda não a alterou.', flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print('\nMock encerrado. Dados preservados.', flush=True)
    finally:
        server.server_close()


if __name__ == '__main__':
    main()
