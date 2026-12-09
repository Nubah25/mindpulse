# mindpulse_api.api.ChatApi

## Load the API package
```dart
import 'package:mindpulse_api/api.dart';
```

All URIs are relative to *http://localhost:4000/api/v1*

Method | HTTP request | Description
------------- | ------------- | -------------
[**clearCompanionMemory**](ChatApi.md#clearcompanionmemory) | **DELETE** /chat/memory | 
[**createConversation**](ChatApi.md#createconversation) | **POST** /chat/conversations | 
[**forgetCompanionMemory**](ChatApi.md#forgetcompanionmemory) | **DELETE** /chat/memory/{id} | 
[**getConversation**](ChatApi.md#getconversation) | **GET** /chat/conversations/{id} | 
[**listCompanionMemory**](ChatApi.md#listcompanionmemory) | **GET** /chat/memory | 
[**listConversations**](ChatApi.md#listconversations) | **GET** /chat/conversations | 
[**retryChatReply**](ChatApi.md#retrychatreply) | **POST** /chat/conversations/{id}/retry | 
[**sendChatMessage**](ChatApi.md#sendchatmessage) | **POST** /chat/conversations/{id}/messages | 


# **clearCompanionMemory**
> clearCompanionMemory()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ChatApi();

try {
    api_instance.clearCompanionMemory();
} catch (e) {
    print('Exception when calling ChatApi->clearCompanionMemory: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: Not defined

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createConversation**
> Conversation createConversation(createConversationRequest)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ChatApi();
final createConversationRequest = CreateConversationRequest(); // CreateConversationRequest | 

try {
    final result = api_instance.createConversation(createConversationRequest);
    print(result);
} catch (e) {
    print('Exception when calling ChatApi->createConversation: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **createConversationRequest** | [**CreateConversationRequest**](CreateConversationRequest.md)|  | [optional] 

### Return type

[**Conversation**](Conversation.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **forgetCompanionMemory**
> forgetCompanionMemory(id)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ChatApi();
final id = id_example; // String | 

try {
    api_instance.forgetCompanionMemory(id);
} catch (e) {
    print('Exception when calling ChatApi->forgetCompanionMemory: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

void (empty response body)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getConversation**
> Conversation getConversation(id)



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ChatApi();
final id = id_example; // String | 

try {
    final result = api_instance.getConversation(id);
    print(result);
} catch (e) {
    print('Exception when calling ChatApi->getConversation: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**Conversation**](Conversation.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listCompanionMemory**
> List<CompanionMemory> listCompanionMemory()



What the companion remembers about the person (things they told it), newest first.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ChatApi();

try {
    final result = api_instance.listCompanionMemory();
    print(result);
} catch (e) {
    print('Exception when calling ChatApi->listCompanionMemory: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<CompanionMemory>**](CompanionMemory.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **listConversations**
> List<ConversationSummary> listConversations()



### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ChatApi();

try {
    final result = api_instance.listConversations();
    print(result);
} catch (e) {
    print('Exception when calling ChatApi->listConversations: $e\n');
}
```

### Parameters
This endpoint does not need any parameter.

### Return type

[**List<ConversationSummary>**](ConversationSummary.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **retryChatReply**
> ChatReply retryChatReply(id)



Regenerate the companion's reply to the person's last message when that reply failed (a fallback). The message is not posted twice. Same response (or text/event-stream) as sending a message.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ChatApi();
final id = id_example; // String | 

try {
    final result = api_instance.retryChatReply(id);
    print(result);
} catch (e) {
    print('Exception when calling ChatApi->retryChatReply: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 

### Return type

[**ChatReply**](ChatReply.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **sendChatMessage**
> ChatReply sendChatMessage(id, sendChatMessageRequest)



Crisis pipeline (keywords + classifier) runs before any LLM call. Crisis → fixed safety message + emergency supportEvent. Rate-limited.

### Example
```dart
import 'package:mindpulse_api/api.dart';
// TODO Configure HTTP Bearer authorization: bearerAuth
// Case 1. Use String Token
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken('YOUR_ACCESS_TOKEN');
// Case 2. Use Function which generate token.
// String yourTokenGeneratorFunction() { ... }
//defaultApiClient.getAuthentication<HttpBearerAuth>('bearerAuth').setAccessToken(yourTokenGeneratorFunction);

final api_instance = ChatApi();
final id = id_example; // String | 
final sendChatMessageRequest = SendChatMessageRequest(); // SendChatMessageRequest | 

try {
    final result = api_instance.sendChatMessage(id, sendChatMessageRequest);
    print(result);
} catch (e) {
    print('Exception when calling ChatApi->sendChatMessage: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **id** | **String**|  | 
 **sendChatMessageRequest** | [**SendChatMessageRequest**](SendChatMessageRequest.md)|  | 

### Return type

[**ChatReply**](ChatReply.md)

### Authorization

[bearerAuth](../README.md#bearerAuth)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

