import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/api/api_error_mapper.dart';
import '../../../core/api/dio_provider.dart';
import '../../../core/api/temporary_image.dart';
import '../../../gen/api.dart';
import 'search_product.dart';
import 'search_query.dart';

part 'search_repository.g.dart';

/// Product search and image upload (`/api/products/search`,
/// `/api/products/search-by-image`, `/api/uploads/images`). Failures are
/// `ApiFailure`s.
class SearchRepository {
  const SearchRepository(this._api);

  final Api _api;

  /// `POST /api/products/search` (public). Sort, price and filter values are
  /// not sent: the website's search does not send them either.
  Future<ProductSearchPage> searchKeyword(SearchQuery query, int page) async {
    final response = await guardApi(
      () => _api.products.searchPurchaseProducts(
        body: SearchPurchaseProductsRequest(
          channel: SearchPurchaseProductsRequestChannel.fromJson(
            query.channel.apiValue,
          ),
          keyword: query.keyword.trim(),
          page: page,
          pageSize: SearchQuery.pageSize,
          language: query.language,
        ),
      ),
    );
    final data = response.data;
    return ProductSearchPage.fromResponse(
      items: [
        for (final item in data.items)
          SearchProduct(
            id: item.id,
            channel: item.channel,
            title: localizedText(item.title, query.language),
            sourceUrl: item.sourceUrl,
            imageUrl: item.images.isEmpty ? null : item.images.first,
            priceCnyCents: item.price.unitPriceCents,
          ),
      ],
      page: data.page,
      pageSize: data.pageSize,
      total: data.total,
    );
  }

  /// `POST /api/products/search-by-image` (needs a session). [SearchQuery.img]
  /// is an upload id, or an https URL sent as `image_url`.
  Future<ProductSearchPage> searchImage(SearchQuery query, int page) async {
    final response = await guardApi(
      () => _api.products.searchProductsByImage(
        body: SearchProductsByImageRequest(
          channel: SearchProductsByImageRequestChannel.fromJson(
            query.channel.apiValue,
          ),
          imageUrl: query.imageIsUrl ? query.img : null,
          uploadId: query.imageIsUrl ? null : query.img,
          page: page,
          pageSize: SearchQuery.pageSize,
          language: query.language,
        ),
      ),
    );
    final data = response.data;
    return ProductSearchPage.fromResponse(
      items: [
        for (final item in data.items)
          SearchProduct(
            id: item.id,
            channel: item.channel,
            title: localizedText(item.title, query.language),
            sourceUrl: item.sourceUrl,
            imageUrl: item.images.isEmpty ? null : item.images.first,
            priceCnyCents: item.price.unitPriceCents,
          ),
      ],
      page: data.page,
      pageSize: data.pageSize,
      total: data.total,
    );
  }

  /// One page for [query]: image search when it has an image, else keyword.
  /// A query with neither keyword nor image is empty without a request, as
  /// on the website.
  Future<ProductSearchPage> search(SearchQuery query, int page) async {
    if (query.isEmpty) {
      return const ProductSearchPage(items: [], hasMore: false);
    }
    return query.isImage
        ? searchImage(query, page)
        : searchKeyword(query, page);
  }

  /// `POST /api/uploads/images` with `temporary=true`: the id to search with.
  Future<String> uploadSearchImage(List<int> jpegBytes) =>
      uploadTemporaryJpeg(_api, jpegBytes, filename: 'search.jpg');

  /// The uploaded image (`GET /api/uploads/images/{id}`, owner only).
  Future<List<int>> readUploadedImage(String id) =>
      guardApi(() => _api.uploads.readClientImage(id: id));
}

@Riverpod(keepAlive: true)
SearchRepository searchRepository(Ref ref) =>
    SearchRepository(ref.watch(apiProvider));
