/// One operation of the app's contract (`app/contract/app.v1.yaml`).
class ContractRoute {
  const ContractRoute(this.method, this.template, this.operationId);

  /// `GET`, `POST`, ...
  final String method;

  /// The path template, e.g. `/bots/{id}/images/{imageId}`.
  final String template;
  final String operationId;

  /// `GET /bots/{id}`: how handlers are keyed.
  String get key => '$method $template';
}

/// A request path matched to a [ContractRoute].
class RouteMatch {
  const RouteMatch(this.route, this.params);

  final ContractRoute route;

  /// The template's `{name}`s, decoded.
  final Map<String, String> params;
}

/// What the path of a request is, against the contract.
sealed class RouteLookup {
  const RouteLookup();
}

final class RouteFound extends RouteLookup {
  const RouteFound(this.match);
  final RouteMatch match;
}

/// The path is in the contract, but not with this method.
final class RouteWrongMethod extends RouteLookup {
  const RouteWrongMethod();
}

/// The path is not in the contract at all.
final class RouteUnknown extends RouteLookup {
  const RouteUnknown();
}

/// Matches request paths to contract templates. A literal segment beats a
/// `{param}` (`/devices/self/rotate` before `/devices/{id}/...`).
class HermesRouteTable {
  HermesRouteTable(Iterable<ContractRoute> routes)
    : _entries = [for (final r in routes) _Entry(r)]
        ..sort((a, b) => a.params.compareTo(b.params));

  final List<_Entry> _entries;

  RouteLookup lookup(String method, String path) {
    var pathKnown = false;
    final m = method.toUpperCase();
    for (final e in _entries) {
      final match = e.regex.firstMatch(path);
      if (match == null) continue;
      if (e.route.method != m) {
        pathKnown = true;
        continue;
      }
      return RouteFound(
        RouteMatch(e.route, {
          for (var i = 0; i < e.names.length; i++)
            e.names[i]: Uri.decodeComponent(match.group(i + 1)!),
        }),
      );
    }
    return pathKnown ? const RouteWrongMethod() : const RouteUnknown();
  }

  /// The route for [key] (`GET /bots`), or null when the contract has none.
  ContractRoute? route(String key) =>
      _entries.map((e) => e.route).where((r) => r.key == key).firstOrNull;
}

class _Entry {
  _Entry(this.route) {
    final pattern = StringBuffer('^');
    for (final segment in route.template.split('/').skip(1)) {
      pattern.write('/');
      final p = RegExp(r'^\{(\w+)\}$').firstMatch(segment);
      if (p != null) {
        names.add(p.group(1)!);
        pattern.write('([^/]+)');
      } else {
        pattern.write(RegExp.escape(segment));
      }
    }
    pattern.write(r'/?$');
    regex = RegExp(pattern.toString());
  }

  final ContractRoute route;
  final names = <String>[];
  late final RegExp regex;
  int get params => names.length;
}
