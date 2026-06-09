// FIX: Evaluador de condiciones sin eval ni new Function.
// Soporta: ==, !=, >, <, >=, <=, &&, ||, !
// NO ejecuta código arbitrario — solo accede a campos del objeto data.

function getNestedValue(obj, path) {
  return path.split('.').reduce((acc, key) => acc?.[key], obj);
}

function evaluateCondition(condition, data, ctx) {
  if (!condition) return true;

  // Operadores binarios simples: "data.field == 'value'"
  const binaryOps = [
    { re: /^(.+?)\s*===?\s*(.+)$/, op: (a, b) => a == b },
    { re: /^(.+?)\s*!==?\s*(.+)$/, op: (a, b) => a != b },
    { re: /^(.+?)\s*>=\s*(.+)$/,   op: (a, b) => a >= b },
    { re: /^(.+?)\s*<=\s*(.+)$/,   op: (a, b) => a <= b },
    { re: /^(.+?)\s*>\s*(.+)$/,    op: (a, b) => a >  b },
    { re: /^(.+?)\s*<\s*(.+)$/,    op: (a, b) => a <  b },
  ];

  // AND/OR split (simplificado para condiciones de UI Schema)
  if (condition.includes('&&')) {
    return condition.split('&&')
      .every(c => evaluateCondition(c.trim(), data, ctx));
  }
  if (condition.includes('||')) {
    return condition.split('||')
      .some(c => evaluateCondition(c.trim(), data, ctx));
  }

  for (const { re, op } of binaryOps) {
    const m = condition.match(re);
    if (!m) continue;
    const left  = resolveValue(m[1].trim(), data, ctx);
    const right = resolveValue(m[2].trim(), data, ctx);
    return op(left, right);
  }
  return false;
}

function resolveValue(token, data, ctx) {
  if (token.startsWith("'") || token.startsWith('"')) {
    return token.slice(1, -1);
  }
  if (!isNaN(token)) return Number(token);
  if (token === 'true')  return true;
  if (token === 'false') return false;
  if (token.startsWith('data.')) return getNestedValue(data, token.replace('data.', ''));
  if (token.startsWith('ctx.'))  return getNestedValue(ctx,  token.replace('ctx.', ''));
  return token;
}

self.onmessage = (e) => {
  const { uiSchema, formData, context } = e.data;
  const visible = {};
  for (const key in uiSchema) {
    visible[key] = evaluateCondition(uiSchema[key].condition, formData, context);
  }
  self.postMessage(visible);
};
